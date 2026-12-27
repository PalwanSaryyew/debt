import 'package:debt_tracker/data/database_helper.dart';
import 'package:debt_tracker/l10n/app_localizations.dart';
import 'package:debt_tracker/main.dart';
import 'package:debt_tracker/models/debt_models.dart';
import 'package:debt_tracker/services/google_drive_service.dart';
import 'package:debt_tracker/state/app_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeCloudBackupService implements CloudBackupService {
  CloudUser? _user;
  BackupSnapshot? storedSnapshot;
  int uploadCount = 0;

  @override
  CloudUser? get currentUser => _user;

  @override
  Future<CloudUser?> restoreSessionSilently() async => _user;

  @override
  Future<CloudUser> signIn() async {
    _user = const CloudUser(
      id: 'user-1',
      email: 'test@example.com',
      displayName: 'Test User',
    );
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<DateTime> uploadBackup(
    BackupSnapshot snapshot, {
    bool interactive = true,
  }) async {
    if (_user == null) {
      throw const CloudBackupException('Not signed in');
    }
    storedSnapshot = BackupSnapshot.fromJsonString(snapshot.toJsonString());
    uploadCount++;
    return DateTime.now();
  }

  @override
  Future<BackupSnapshot?> downloadBackup({bool interactive = true}) async {
    if (_user == null) {
      throw const CloudBackupException('Not signed in');
    }
    return storedSnapshot;
  }
}

void main() {
  sqfliteFfiInit();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('All 4 languages (tr, ru, en, tk) have identical non-empty keys', () {
    final all = AppStrings.allTranslations;
    expect(all.keys.toSet(), equals({'tr', 'ru', 'en', 'tk'}));

    final enKeys = all['en']!.keys.toSet();
    for (final langCode in ['tr', 'ru', 'en', 'tk']) {
      final map = all[langCode]!;
      expect(
        map.keys.toSet(),
        equals(enKeys),
        reason: 'Key mismatch for language: $langCode',
      );
      for (final entry in map.entries) {
        expect(
          entry.value.trim().isNotEmpty,
          isTrue,
          reason: 'Empty translation for $langCode.${entry.key}',
        );
      }
    }
  });

  test('SQLite offline CRUD, partial payments, and backup round-trip', () async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(db.close);

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await state.initialize();

    // Work offline
    state.setOnlineForTest(false);
    final person = await state.addPerson(name: 'Ahmet', phone: '+99361000000');
    final debt = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 1000,
      currency: 'TMT',
      note: 'Kira desteği',
    );

    // Partial payment 1: 400 TMT
    await state.addPayment(debtId: debt.id, amount: 400, note: 'İlk taksit');
    var overview = state.findPersonById(person.id)!;
    expect(overview.debts.length, 1);
    expect(overview.debts.first.paidAmount, 400);
    expect(overview.debts.first.remainingAmount, 600);
    expect(overview.debts.first.isSettled, isFalse);
    expect(state.pendingSync, isTrue);
    expect(cloud.uploadCount, 0);

    // Partial payment 2: 600 TMT -> settled
    await state.addPayment(debtId: debt.id, amount: 600, note: 'Son taksit');
    overview = state.findPersonById(person.id)!;
    expect(overview.debts.first.paidAmount, 1000);
    expect(overview.debts.first.remainingAmount, 0);
    expect(overview.debts.first.isSettled, isTrue);

    // Sign in and go online -> automatic sync triggers
    await state.signInToGoogle();
    state.setOnlineForTest(true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cloud.uploadCount, greaterThanOrEqualTo(1));
    expect(cloud.storedSnapshot, isNotNull);
    expect(cloud.storedSnapshot!.people.length, 1);
    expect(cloud.storedSnapshot!.debts.length, 1);
    expect(cloud.storedSnapshot!.payments.length, 2);

    // Delete locally and restore from cloud
    await state.deletePerson(person.id);
    expect(state.people, isEmpty);

    final restoreResult = await state.restoreFromDrive();
    expect(restoreResult, RestoreResult.restored);
    expect(state.people.length, 1);
    expect(state.people.first.person.name, 'Ahmet');
    expect(state.people.first.debts.first.payments.length, 2);

    state.dispose();
  });

  test('Editing person name or debt details preserves all debts and payments',
      () async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(db.close);

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await state.initialize();

    final person = await state.addPerson(name: 'Kemal', phone: '+99361111111');
    final debt = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 1000,
      currency: 'TMT',
      note: 'İlk not',
    );
    await state.addPayment(debtId: debt.id, amount: 350, note: '1. ödeme');

    // Rename person -> debts and payments must remain intact
    await state.updatePerson(person.copyWith(name: 'Kemal Yılmaz'));
    var overview = state.findPersonById(person.id)!;
    expect(overview.person.name, 'Kemal Yılmaz');
    expect(overview.debts.length, 1);
    expect(overview.debts.first.payments.length, 1);
    expect(overview.debts.first.remainingAmount, 650);

    // Edit debt amount/note -> payments must remain intact
    await state.updateDebt(debt.copyWith(amount: 1200, note: 'Güncel not'));
    overview = state.findPersonById(person.id)!;
    expect(overview.debts.length, 1);
    expect(overview.debts.first.debt.amount, 1200);
    expect(overview.debts.first.debt.note, 'Güncel not');
    expect(overview.debts.first.payments.length, 1);
    expect(overview.debts.first.paidAmount, 350);
    expect(overview.debts.first.remainingAmount, 850);

    state.dispose();
  });

  testWidgets('App renders, adds debt, records partial payment, switches to Turkmen',
      (tester) async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(() async {
      await tester.runAsync(db.close);
    });

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await tester.runAsync(state.initialize);

    await tester.pumpWidget(DebtTrackerApp(appState: state));
    await tester.pumpAndSettle();

    // Default Turkish UI
    expect(find.text('Borç Takip'), findsOneWidget);
    expect(find.text('Henüz kayıt yok'), findsOneWidget);

    // Add a person + debt via AppState and verify HomeScreen updates
    await tester.runAsync(() async {
      final person = await state.addPerson(name: 'Myrat');
      final debt = await state.addDebt(
        personId: person.id,
        type: DebtType.lent,
        amount: 500,
        currency: 'TMT',
      );
      await state.addPayment(debtId: debt.id, amount: 200);
    });
    await tester.pumpAndSettle();

    expect(find.text('Myrat'), findsOneWidget);
    expect(find.text('+300 TMT'), findsWidgets);

    // Switch language to Turkmen in Settings and verify UI renders without crash
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Ayarlar'), findsOneWidget);

    await tester.tap(find.text('Türkmençe'));
    await tester.pumpAndSettle();
    expect(find.text('Sazlamalar'), findsOneWidget);
    expect(find.text('Google Drive ätiýaçlyk'), findsOneWidget);

    state.dispose();
  });

  test(
      'Person-level payment distributes oldest-first across open debts and respects type/currency',
      () async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(db.close);

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await state.initialize();

    final person = await state.addPerson(name: 'Süleyman');

    final d1 = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 20,
      currency: 'TMT',
      note: '1. borç',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final d2 = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 20,
      currency: 'TMT',
      note: '2. borç',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final d3 = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 20,
      currency: 'TMT',
      note: '3. borç',
    );
    // Unrelated type & currency records that must remain untouched
    final borrowedTmt = await state.addDebt(
      personId: person.id,
      type: DebtType.borrowed,
      amount: 20,
      currency: 'TMT',
      note: 'Benim borcum',
    );
    final lentUsd = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 100,
      currency: 'USD',
      note: 'Dolar alacak',
    );

    // Pay 50 TMT across 3 x 20 TMT receivables -> 2 settled + half of 3rd
    final payments = await state.addPersonPayment(
      personId: person.id,
      type: DebtType.lent,
      currency: 'TMT',
      amount: 50,
      note: 'Toplu ödeme',
    );

    expect(payments.length, 3);
    expect(payments.map((p) => p.amount).toList(), [20.0, 20.0, 10.0]);
    expect(payments.every((p) => p.note == 'Toplu ödeme'), isTrue);

    final overview = state.findPersonById(person.id)!;
    DebtWithPayments byId(String id) =>
        overview.debts.firstWhere((d) => d.debt.id == id);

    expect(byId(d1.id).paidAmount, 20);
    expect(byId(d1.id).remainingAmount, 0);
    expect(byId(d1.id).isSettled, isTrue);

    expect(byId(d2.id).paidAmount, 20);
    expect(byId(d2.id).remainingAmount, 0);
    expect(byId(d2.id).isSettled, isTrue);

    expect(byId(d3.id).paidAmount, 10);
    expect(byId(d3.id).remainingAmount, 10);
    expect(byId(d3.id).isSettled, isFalse);
    expect(byId(d3.id).progress, closeTo(0.5, 0.001));

    // Other type & currency remain untouched
    expect(byId(borrowedTmt.id).remainingAmount, 20);
    expect(byId(lentUsd.id).remainingAmount, 100);
    expect(
      overview.totalRemainingFor(type: DebtType.lent, currency: 'TMT'),
      10,
    );

    // Paying the remaining 10 TMT settles the 3rd debt completely
    final finalPayments = await state.addPersonPayment(
      personId: person.id,
      type: DebtType.lent,
      currency: 'TMT',
      amount: 10,
    );
    expect(finalPayments.length, 1);
    expect(finalPayments.first.debtId, d3.id);

    final updatedOverview = state.findPersonById(person.id)!;
    expect(
      updatedOverview.totalRemainingFor(type: DebtType.lent, currency: 'TMT'),
      0,
    );
    expect(
      updatedOverview.debts.firstWhere((d) => d.debt.id == d3.id).isSettled,
      isTrue,
    );

    state.dispose();
  });

  test('Person-level payment handles pre-existing partial payments accurately',
      () async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(db.close);

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await state.initialize();

    final person = await state.addPerson(name: 'Kerim');
    final d1 = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 20,
      currency: 'TMT',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final d2 = await state.addDebt(
      personId: person.id,
      type: DebtType.lent,
      amount: 20,
      currency: 'TMT',
    );

    // Pre-existing 5 TMT payment on d1 (15 TMT remaining)
    await state.addPayment(debtId: d1.id, amount: 5);

    // Person pays 25 TMT -> 15 completes d1, 10 partially pays d2
    final payments = await state.addPersonPayment(
      personId: person.id,
      type: DebtType.lent,
      currency: 'TMT',
      amount: 25,
    );
    expect(payments.length, 2);
    expect(payments[0].debtId, d1.id);
    expect(payments[0].amount, 15);
    expect(payments[1].debtId, d2.id);
    expect(payments[1].amount, 10);

    final overview = state.findPersonById(person.id)!;
    expect(overview.debts.firstWhere((d) => d.debt.id == d1.id).isSettled, true);
    expect(
      overview.debts.firstWhere((d) => d.debt.id == d2.id).remainingAmount,
      10,
    );

    state.dispose();
  });

  testWidgets(
      'PersonDetailScreen shows single person-level Add Payment button and distributes 50 TMT across 3x20 TMT debts',
      (tester) async {
    final db = DatabaseHelper(
      customDbPath: inMemoryDatabasePath,
      databaseFactoryOverride: databaseFactoryFfi,
    );
    addTearDown(() async {
      await tester.runAsync(db.close);
    });

    final cloud = FakeCloudBackupService();
    final state = AppState(
      databaseHelper: db,
      cloudService: cloud,
      enableConnectivityStream: false,
    );
    await tester.runAsync(state.initialize);

    await tester.runAsync(() async {
      final person = await state.addPerson(name: 'Ali');
      await state.addDebt(
        personId: person.id,
        type: DebtType.lent,
        amount: 20,
        currency: 'TMT',
        note: 'Borç 1',
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await state.addDebt(
        personId: person.id,
        type: DebtType.lent,
        amount: 20,
        currency: 'TMT',
        note: 'Borç 2',
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await state.addDebt(
        personId: person.id,
        type: DebtType.lent,
        amount: 20,
        currency: 'TMT',
        note: 'Borç 3',
      );
    });

    await tester.pumpWidget(DebtTrackerApp(appState: state));
    await tester.pumpAndSettle();

    // Open Ali's detail screen
    await tester.tap(find.text('Ali'));
    await tester.pumpAndSettle();

    // Only one person-level "Ödeme Ekle" button (not per-debt)
    expect(find.text('Ödeme Ekle'), findsOneWidget);
    expect(find.text('+60 TMT'), findsOneWidget);

    // Open the person-level payment sheet
    await tester.tap(find.text('Ödeme Ekle'));
    await tester.pumpAndSettle();

    expect(find.text('60 TMT'), findsOneWidget);
    expect(find.text('3 aktif kayıt'), findsOneWidget);

    // Enter 50 TMT and verify live distribution preview
    await tester.enterText(find.byType(TextFormField).first, '50');
    await tester.pumpAndSettle();

    expect(find.text('Ödeme Dağılımı'), findsOneWidget);
    expect(find.text('Kapanacak'), findsNWidgets(2));
    expect(find.text('Kalan: 10 TMT'), findsOneWidget);

    // Save payment and allow sqflite_common_ffi isolate hops to complete
    await tester.tap(find.text('Kaydet'));
    for (var i = 0; i < 20 && find.text('Kaydet').evaluate().isNotEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    // Back on PersonDetailScreen: net balance is +10 TMT, 2 records settled
    expect(find.text('+10 TMT'), findsOneWidget);
    final updatedPerson = state.people.first;
    expect(updatedPerson.debts.where((d) => d.isSettled).length, 2);
    expect(updatedPerson.activeDebtsCount, 1);

    // Scroll down to verify oldest settled card renders "Ödendi"
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Ödendi'), findsNWidgets(2));

    state.dispose();
  });
}
