import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import '../models/debt_models.dart';

class CloudUser {
  const CloudUser({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
}

class CloudBackupException implements Exception {
  const CloudBackupException(
    this.message, {
    this.isConfigurationError = false,
    this.isCanceled = false,
  });

  final String message;
  final bool isConfigurationError;
  final bool isCanceled;

  @override
  String toString() => message;
}

abstract class CloudBackupService {
  CloudUser? get currentUser;

  Future<CloudUser?> restoreSessionSilently();

  Future<CloudUser> signIn();

  Future<void> signOut();

  Future<DateTime> uploadBackup(
    BackupSnapshot snapshot, {
    bool interactive = true,
  });

  Future<BackupSnapshot?> downloadBackup({bool interactive = true});
}

class GoogleDriveBackupService implements CloudBackupService {
  GoogleDriveBackupService({
    this.serverClientId = defaultServerClientId,
  });

  /// Web OAuth Client ID required by Android Credential Manager (`google_sign_in` v7).
  static const String defaultServerClientId =
      '1053890790602-5kte2ca6biuae8old6ji7q3b41muualp.apps.googleusercontent.com';

  static const List<String> _scopes = <String>[
    drive.DriveApi.driveFileScope,
  ];
  static const String _folderName = 'DebtTracker';
  static const String _backupFileName = 'debt_tracker_backup.json';

  final String serverClientId;
  bool _initialized = false;
  GoogleSignInAccount? _account;

  @override
  CloudUser? get currentUser {
    final account = _account;
    if (account == null) return null;
    return CloudUser(
      id: account.id,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
    );
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _initialized = true;
  }

  @override
  Future<CloudUser?> restoreSessionSilently() async {
    try {
      await _ensureInitialized();
      final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
      if (attempt == null) return null;
      _account = await attempt;
      return currentUser;
    } catch (_) {
      // Silent restore should never break offline launch.
      return null;
    }
  }

  @override
  Future<CloudUser> signIn() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: _scopes,
      );
      // Ensure Google Drive file permission is granted right away.
      await account.authorizationClient.authorizationHeaders(
        _scopes,
        promptIfNecessary: true,
      );
      _account = account;
      return currentUser!;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const CloudBackupException(
          'Sign-in canceled',
          isCanceled: true,
        );
      }
      final isConfig =
          e.code == GoogleSignInExceptionCode.clientConfigurationError ||
              e.code == GoogleSignInExceptionCode.providerConfigurationError;
      throw CloudBackupException(
        e.description ?? e.code.name,
        isConfigurationError: isConfig,
      );
    } catch (e) {
      throw CloudBackupException(e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } finally {
      _account = null;
    }
  }

  Future<drive.DriveApi> _createDriveApi({required bool interactive}) async {
    await _ensureInitialized();
    var account = _account;
    if (account == null) {
      final restored = await restoreSessionSilently();
      if (restored != null) {
        account = _account;
      }
    }
    if (account == null) {
      if (!interactive) {
        throw const CloudBackupException('Not signed in');
      }
      await signIn();
      account = _account;
    }
    if (account == null) {
      throw const CloudBackupException('Not signed in');
    }

    final headers = await account.authorizationClient.authorizationHeaders(
      _scopes,
      promptIfNecessary: interactive,
    );
    if (headers == null) {
      throw const CloudBackupException('Drive authorization required');
    }
    return drive.DriveApi(_AuthenticatedHttpClient(headers));
  }

  Future<String> _findOrCreateFolderId(drive.DriveApi api) async {
    final result = await api.files.list(
      q: "name = '$_folderName' and mimeType = 'application/vnd.google-apps.folder' and trashed = false",
      spaces: 'drive',
      $fields: 'files(id, name)',
      pageSize: 1,
    );
    final existing = result.files;
    if (existing != null && existing.isNotEmpty && existing.first.id != null) {
      return existing.first.id!;
    }

    final folder = drive.File()
      ..name = _folderName
      ..mimeType = 'application/vnd.google-apps.folder';
    final created = await api.files.create(folder, $fields: 'id');
    if (created.id == null) {
      throw const CloudBackupException('Failed to create DebtTracker folder');
    }
    return created.id!;
  }

  Future<String?> _findBackupFileId(
    drive.DriveApi api, {
    String? folderId,
  }) async {
    final query = folderId != null
        ? "name = '$_backupFileName' and '$folderId' in parents and trashed = false"
        : "name = '$_backupFileName' and trashed = false";
    final result = await api.files.list(
      q: query,
      spaces: 'drive',
      orderBy: 'modifiedTime desc',
      $fields: 'files(id, name, modifiedTime)',
      pageSize: 1,
    );
    final files = result.files;
    if (files != null && files.isNotEmpty) {
      return files.first.id;
    }
    return null;
  }

  @override
  Future<DateTime> uploadBackup(
    BackupSnapshot snapshot, {
    bool interactive = true,
  }) async {
    final api = await _createDriveApi(interactive: interactive);
    final folderId = await _findOrCreateFolderId(api);
    final existingFileId = await _findBackupFileId(api, folderId: folderId);

    final bytes = utf8.encode(snapshot.toJsonString());
    final media = drive.Media(
      Stream<List<int>>.value(bytes),
      bytes.length,
      contentType: 'application/json',
    );

    if (existingFileId != null) {
      final updateMeta = drive.File()..name = _backupFileName;
      await api.files.update(
        updateMeta,
        existingFileId,
        uploadMedia: media,
        $fields: 'id, modifiedTime',
      );
    } else {
      final createMeta = drive.File()
        ..name = _backupFileName
        ..parents = <String>[folderId]
        ..mimeType = 'application/json';
      await api.files.create(
        createMeta,
        uploadMedia: media,
        $fields: 'id, modifiedTime',
      );
    }
    return DateTime.now();
  }

  @override
  Future<BackupSnapshot?> downloadBackup({bool interactive = true}) async {
    final api = await _createDriveApi(interactive: interactive);
    final fileId = await _findBackupFileId(api);
    if (fileId == null) {
      return null;
    }

    final response = await api.files.get(
      fileId,
      downloadOptions: drive.DownloadOptions.fullMedia,
    );
    if (response is! drive.Media) {
      throw const CloudBackupException('Unexpected response from Google Drive');
    }

    final chunks = <int>[];
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
    }
    final rawJson = utf8.decode(chunks);
    return BackupSnapshot.fromJsonString(rawJson);
  }
}

class _AuthenticatedHttpClient extends http.BaseClient {
  _AuthenticatedHttpClient(this._headers);

  final Map<String, String> _headers;
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
    super.close();
  }
}
