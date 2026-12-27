import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/database_helper.dart';
import '../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../services/google_drive_service.dart';

enum SyncStatus {
  notConnected,
  offline,
  syncing,
  pending,
  synced,
  error,
}

enum HomeFilter {
  all,
  receivable,
  debt,
  settled,
}

class AppState extends ChangeNotifier {
  AppState({
    required DatabaseHelper databaseHelper,
    required CloudBackupService cloudService,
    Connectivity? connectivity,
    this.enableConnectivityStream = true,
  })  : _db = databaseHelper,
        _cloud = cloudService,
        _connectivity = connectivity ?? Connectivity();

  static const _prefLanguage = 'app_language';
  static const _prefThemeMode = 'app_theme_mode';
  static const _prefDefaultCurrency = 'default_currency';
  static const _prefAutoBackup = 'auto_backup_enabled';
  static const _prefPendingSync = 'pending_sync';
  static const _prefLastBackupAt = 'last_backup_at';

  final DatabaseHelper _db;
  final CloudBackupService _cloud;
  final Connectivity _connectivity;
  final bool enableConnectivityStream;
  final Uuid _uuid = const Uuid();

  SharedPreferences? _prefs;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _autoSyncTimer;

  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isOnline = true;
  bool _autoBackupEnabled = true;
  bool _pendingSync = false;
  DateTime? _lastBackupAt;
  String? _lastSyncError;
  bool _lastErrorIsConfig = false;

  AppLanguage _language = AppLanguage.tr;
  ThemeMode _themeMode = ThemeMode.system;
  String _defaultCurrency = 'TMT';
  HomeFilter _activeFilter = HomeFilter.all;
  String _searchQuery = '';

  List<PersonOverview> _people = const [];

  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  bool get autoBackupEnabled => _autoBackupEnabled;
  bool get pendingSync => _pendingSync;
  DateTime? get lastBackupAt => _lastBackupAt;
  String? get lastSyncError => _lastSyncError;
  bool get lastErrorIsConfig => _lastErrorIsConfig;

  CloudUser? get signedInUser => _cloud.currentUser;
  AppLanguage get language => _language;
  AppStrings get strings => AppStrings(_language);
  ThemeMode get themeMode => _themeMode;
  String get defaultCurrency => _defaultCurrency;
  HomeFilter get activeFilter => _activeFilter;
  String get searchQuery => _searchQuery;
  List<PersonOverview> get people => _people;

  SyncStatus get syncStatus {
    if (_isSyncing) return SyncStatus.syncing;
    if (signedInUser == null) return SyncStatus.notConnected;
    if (!_isOnline) return SyncStatus.offline;
    if (_lastSyncError != null) return SyncStatus.error;
    if (_pendingSync) return SyncStatus.pending;
    return SyncStatus.synced;
  }

  /// Totals across all people, grouped by currency code.
  Map<String, CurrencyTotals> get globalTotalsByCurrency {
    final map = <String, CurrencyTotals>{};
    for (final overview in _people) {
      for (final entry in overview.totalsByCurrency.entries) {
        final existing = map[entry.key];
        map[entry.key] = CurrencyTotals(
          currency: entry.key,
          lentRemaining:
              (existing?.lentRemaining ?? 0) + entry.value.lentRemaining,
          borrowedRemaining: (existing?.borrowedRemaining ?? 0) +
              entry.value.borrowedRemaining,
        );
      }
    }
    if (map.isEmpty) {
      map[_defaultCurrency] = CurrencyTotals(
        currency: _defaultCurrency,
        lentRemaining: 0,
        borrowedRemaining: 0,
      );
    }
    return map;
  }

  List<PersonOverview> get filteredPeople {
    final q = _searchQuery.trim().toLowerCase();
    return _people.where((overview) {
      // Search filter
      if (q.isNotEmpty) {
        final nameMatches = overview.person.name.toLowerCase().contains(q);
        final phoneMatches =
            (overview.person.phone ?? '').toLowerCase().contains(q);
        final personNoteMatches =
            (overview.person.note ?? '').toLowerCase().contains(q);
        final debtNoteMatches = overview.debts
            .any((d) => (d.debt.note ?? '').toLowerCase().contains(q));
        if (!nameMatches &&
            !phoneMatches &&
            !personNoteMatches &&
            !debtNoteMatches) {
          return false;
        }
      }

      // Status filter
      switch (_activeFilter) {
        case HomeFilter.all:
          return true;
        case HomeFilter.receivable:
          return overview.hasPositiveReceivable;
        case HomeFilter.debt:
          return overview.hasNegativeDebt;
        case HomeFilter.settled:
          return overview.isAllSettled;
      }
    }).toList();
  }

  PersonOverview? findPersonById(String personId) {
    for (final item in _people) {
      if (item.person.id == personId) return item;
    }
    return null;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    _prefs = await SharedPreferences.getInstance();
    _language = AppLanguage.fromCode(_prefs?.getString(_prefLanguage));
    _defaultCurrency = _prefs?.getString(_prefDefaultCurrency) ?? 'TMT';
    _autoBackupEnabled = _prefs?.getBool(_prefAutoBackup) ?? true;
    _pendingSync = _prefs?.getBool(_prefPendingSync) ?? false;

    final themeRaw = _prefs?.getString(_prefThemeMode);
    _themeMode = switch (themeRaw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final lastBackupRaw = _prefs?.getString(_prefLastBackupAt);
    if (lastBackupRaw != null) {
      _lastBackupAt = DateTime.tryParse(lastBackupRaw)?.toLocal();
    }

    await _reloadPeople();

    if (enableConnectivityStream) {
      await _initConnectivity();
    }

    // Attempt silent Google Sign-In restore in the background (never blocks offline use).
    await _cloud.restoreSessionSilently();

    _isLoading = false;
    notifyListeners();

    if (_pendingSync && _isOnline && _autoBackupEnabled && signedInUser != null) {
      unawaited(backupToDrive(interactive: false));
    }
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _isOnline = _hasConnection(results);
      _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
        final nowOnline = _hasConnection(results);
        final becameOnline = !_isOnline && nowOnline;
        _isOnline = nowOnline;
        notifyListeners();

        if (becameOnline &&
            _pendingSync &&
            _autoBackupEnabled &&
            signedInUser != null) {
          unawaited(backupToDrive(interactive: false));
        }
      });
    } catch (_) {
      _isOnline = true;
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Helper for tests to simulate connectivity transitions.
  void setOnlineForTest(bool online) {
    final becameOnline = !_isOnline && online;
    _isOnline = online;
    notifyListeners();
    if (becameOnline &&
        _pendingSync &&
        _autoBackupEnabled &&
        signedInUser != null) {
      unawaited(backupToDrive(interactive: false));
    }
  }

  Future<void> _reloadPeople() async {
    _people = await _db.getPersonOverviews();
  }

  // ---- Search & Filter ----

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setFilter(HomeFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    notifyListeners();
  }

  // ---- Preferences ----

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    await _prefs?.setString(_prefLanguage, lang.code);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs?.setString(_prefThemeMode, raw);
    notifyListeners();
  }

  Future<void> setDefaultCurrency(String currencyCode) async {
    if (_defaultCurrency == currencyCode) return;
    _defaultCurrency = currencyCode;
    await _prefs?.setString(_prefDefaultCurrency, currencyCode);
    notifyListeners();
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    _autoBackupEnabled = enabled;
    await _prefs?.setBool(_prefAutoBackup, enabled);
    notifyListeners();

    if (enabled && _pendingSync && _isOnline && signedInUser != null) {
      unawaited(backupToDrive(interactive: false));
    }
  }

  // ---- Local CRUD (always works offline) ----

  Future<Person> addPerson({
    required String name,
    String? phone,
    String? note,
  }) async {
    final now = DateTime.now();
    final person = Person(
      id: _uuid.v4(),
      name: name.trim(),
      phone: _cleanOptional(phone),
      note: _cleanOptional(note),
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertPerson(person);
    await _afterLocalMutation();
    return person;
  }

  Future<void> updatePerson(Person person) async {
    final updated = person.copyWith(
      name: person.name.trim(),
      phone: _cleanOptional(person.phone),
      clearPhone: _cleanOptional(person.phone) == null,
      note: _cleanOptional(person.note),
      clearNote: _cleanOptional(person.note) == null,
      updatedAt: DateTime.now(),
    );
    await _db.upsertPerson(updated);
    await _afterLocalMutation();
  }

  Future<void> deletePerson(String personId) async {
    await _db.deletePerson(personId);
    await _afterLocalMutation();
  }

  Future<DebtRecord> addDebt({
    required String personId,
    required DebtType type,
    required double amount,
    required String currency,
    String? note,
    DateTime? dueDate,
  }) async {
    final now = DateTime.now();
    final debt = DebtRecord(
      id: _uuid.v4(),
      personId: personId,
      type: type,
      amount: amount,
      currency: currency,
      note: _cleanOptional(note),
      dueDate: dueDate,
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertDebt(debt);
    await _afterLocalMutation();
    return debt;
  }

  Future<void> updateDebt(DebtRecord debt) async {
    final updated = debt.copyWith(
      note: _cleanOptional(debt.note),
      clearNote: _cleanOptional(debt.note) == null,
      updatedAt: DateTime.now(),
    );
    await _db.upsertDebt(updated);
    await _afterLocalMutation();
  }

  Future<void> deleteDebt(String debtId) async {
    await _db.deleteDebt(debtId);
    await _afterLocalMutation();
  }

  Future<Payment> addPayment({
    required String debtId,
    required double amount,
    DateTime? paidAt,
    String? note,
  }) async {
    final now = DateTime.now();
    final payment = Payment(
      id: _uuid.v4(),
      debtId: debtId,
      amount: amount,
      note: _cleanOptional(note),
      paidAt: paidAt ?? now,
      createdAt: now,
    );
    await _db.insertPayment(payment);
    await _afterLocalMutation();
    return payment;
  }

  /// Distributes [amount] across the person's open debts of [type] and
  /// [currency] starting from the oldest record (FIFO), saving all resulting
  /// payments in a single transaction.
  Future<List<Payment>> addPersonPayment({
    required String personId,
    required DebtType type,
    required String currency,
    required double amount,
    DateTime? paidAt,
    String? note,
  }) async {
    final overview = findPersonById(personId);
    if (overview == null) return const [];

    final allocations = overview.planPaymentAllocation(
      type: type,
      currency: currency,
      amount: amount,
    );
    if (allocations.isEmpty) return const [];

    final now = DateTime.now();
    final effectivePaidAt = paidAt ?? now;
    final cleanNote = _cleanOptional(note);

    final payments = allocations
        .map(
          (allocation) => Payment(
            id: _uuid.v4(),
            debtId: allocation.item.debt.id,
            amount: allocation.allocatedAmount,
            note: cleanNote,
            paidAt: effectivePaidAt,
            createdAt: now,
          ),
        )
        .toList();

    await _db.insertPayments(payments);
    await _afterLocalMutation();
    return payments;
  }

  Future<void> deletePayment(String paymentId) async {
    await _db.deletePayment(paymentId);
    await _afterLocalMutation();
  }

  Future<void> markDebtFullyPaid(DebtWithPayments item) async {
    if (item.isSettled) return;
    await addPayment(
      debtId: item.debt.id,
      amount: item.remainingAmount,
      paidAt: DateTime.now(),
    );
  }

  String? _cleanOptional(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  Future<void> _afterLocalMutation() async {
    await _reloadPeople();
    _pendingSync = true;
    await _prefs?.setBool(_prefPendingSync, true);
    notifyListeners();

    if (_autoBackupEnabled && _isOnline && signedInUser != null) {
      _autoSyncTimer?.cancel();
      _autoSyncTimer = Timer(const Duration(seconds: 2), () {
        unawaited(backupToDrive(interactive: false));
      });
    }
  }

  // ---- Google Drive Sync ----

  Future<bool> signInToGoogle() async {
    _lastSyncError = null;
    _lastErrorIsConfig = false;
    notifyListeners();

    try {
      await _cloud.signIn();
      notifyListeners();
      if (_pendingSync && _isOnline && _autoBackupEnabled) {
        unawaited(backupToDrive(interactive: false));
      }
      return true;
    } on CloudBackupException catch (e) {
      if (!e.isCanceled) {
        _lastSyncError = e.message;
        _lastErrorIsConfig = e.isConfigurationError;
      }
      notifyListeners();
      return false;
    } catch (e) {
      _lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> signOutFromGoogle() async {
    _autoSyncTimer?.cancel();
    await _cloud.signOut();
    _lastSyncError = null;
    _lastErrorIsConfig = false;
    notifyListeners();
  }

  Future<bool> backupToDrive({bool interactive = true}) async {
    if (_isSyncing) return false;
    if (!_isOnline) {
      if (interactive) {
        _lastSyncError = strings.offlineCannotSync;
        notifyListeners();
      }
      return false;
    }

    _isSyncing = true;
    _lastSyncError = null;
    _lastErrorIsConfig = false;
    notifyListeners();

    try {
      final snapshot = await _db.exportSnapshot();
      final backedUpAt = await _cloud.uploadBackup(
        snapshot,
        interactive: interactive,
      );
      _lastBackupAt = backedUpAt;
      _pendingSync = false;
      await _prefs?.setBool(_prefPendingSync, false);
      await _prefs?.setString(
        _prefLastBackupAt,
        backedUpAt.toUtc().toIso8601String(),
      );
      return true;
    } on CloudBackupException catch (e) {
      if (!e.isCanceled) {
        _lastSyncError = e.message;
        _lastErrorIsConfig = e.isConfigurationError;
      }
      return false;
    } catch (e) {
      _lastSyncError = e.toString();
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Returns `true` if a backup was restored, `false` if no backup existed or an error occurred.
  Future<RestoreResult> restoreFromDrive() async {
    if (_isSyncing) return RestoreResult.busy;
    if (!_isOnline) {
      _lastSyncError = strings.offlineCannotSync;
      notifyListeners();
      return RestoreResult.offline;
    }

    _isSyncing = true;
    _lastSyncError = null;
    _lastErrorIsConfig = false;
    notifyListeners();

    try {
      final snapshot = await _cloud.downloadBackup(interactive: true);
      if (snapshot == null) {
        return RestoreResult.notFound;
      }
      await _db.importSnapshot(snapshot);
      await _reloadPeople();
      _pendingSync = false;
      _lastBackupAt = snapshot.exportedAt;
      await _prefs?.setBool(_prefPendingSync, false);
      await _prefs?.setString(
        _prefLastBackupAt,
        snapshot.exportedAt.toUtc().toIso8601String(),
      );
      return RestoreResult.restored;
    } on CloudBackupException catch (e) {
      if (!e.isCanceled) {
        _lastSyncError = e.message;
        _lastErrorIsConfig = e.isConfigurationError;
      }
      return RestoreResult.error;
    } catch (e) {
      _lastSyncError = e.toString();
      return RestoreResult.error;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    _connectivitySub?.cancel();
    super.dispose();
  }
}

enum RestoreResult {
  restored,
  notFound,
  offline,
  busy,
  error,
}
