import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/debt_models.dart';

class DatabaseHelper {
  DatabaseHelper({
    this.customDbPath,
    DatabaseFactory? databaseFactoryOverride,
  }) : _databaseFactory = databaseFactoryOverride;

  final String? customDbPath;
  final DatabaseFactory? _databaseFactory;
  Database? _db;

  static const String _dbName = 'debt_tracker.db';
  static const int _dbVersion = 1;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _openDatabase();
    return _db!;
  }

  Future<Database> _openDatabase() async {
    final factory = _databaseFactory ?? databaseFactory;
    final path = customDbPath ?? p.join(await factory.getDatabasesPath(), _dbName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE people (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              phone TEXT,
              note TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE debts (
              id TEXT PRIMARY KEY,
              person_id TEXT NOT NULL,
              type TEXT NOT NULL,
              amount REAL NOT NULL,
              currency TEXT NOT NULL,
              note TEXT,
              due_date TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              FOREIGN KEY (person_id) REFERENCES people(id) ON DELETE CASCADE
            )
          ''');

          await db.execute('''
            CREATE TABLE payments (
              id TEXT PRIMARY KEY,
              debt_id TEXT NOT NULL,
              amount REAL NOT NULL,
              note TEXT,
              paid_at TEXT NOT NULL,
              created_at TEXT NOT NULL,
              FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE
            )
          ''');

          await db.execute(
            'CREATE INDEX idx_debts_person_id ON debts(person_id)',
          );
          await db.execute(
            'CREATE INDEX idx_payments_debt_id ON payments(debt_id)',
          );
        },
      ),
    );
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _db = null;
  }

  // ---- People ----

  Future<void> upsertPerson(Person person) async {
    final db = await database;
    final data = person.toMap();
    final updated = await db.update(
      'people',
      data,
      where: 'id = ?',
      whereArgs: [person.id],
    );
    if (updated == 0) {
      await db.insert('people', data);
    }
  }

  Future<void> deletePerson(String personId) async {
    final db = await database;
    await db.delete('people', where: 'id = ?', whereArgs: [personId]);
  }

  Future<List<Person>> getPeople() async {
    final db = await database;
    final rows = await db.query('people', orderBy: 'LOWER(name) ASC');
    return rows.map(Person.fromMap).toList();
  }

  // ---- Debts ----

  Future<void> upsertDebt(DebtRecord debt) async {
    final db = await database;
    final data = debt.toMap();
    final updated = await db.update(
      'debts',
      data,
      where: 'id = ?',
      whereArgs: [debt.id],
    );
    if (updated == 0) {
      await db.insert('debts', data);
    }
  }

  Future<void> deleteDebt(String debtId) async {
    final db = await database;
    await db.delete('debts', where: 'id = ?', whereArgs: [debtId]);
  }

  Future<List<DebtRecord>> getDebts() async {
    final db = await database;
    final rows = await db.query('debts', orderBy: 'created_at DESC');
    return rows.map(DebtRecord.fromMap).toList();
  }

  // ---- Payments ----

  Future<void> insertPayment(Payment payment) async {
    final db = await database;
    await db.insert(
      'payments',
      payment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertPayments(List<Payment> payments) async {
    if (payments.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final payment in payments) {
        await txn.insert(
          'payments',
          payment.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> deletePayment(String paymentId) async {
    final db = await database;
    await db.delete('payments', where: 'id = ?', whereArgs: [paymentId]);
  }

  Future<List<Payment>> getPayments() async {
    final db = await database;
    final rows = await db.query('payments', orderBy: 'paid_at DESC');
    return rows.map(Payment.fromMap).toList();
  }

  // ---- Aggregated fetch ----

  Future<List<PersonOverview>> getPersonOverviews() async {
    final people = await getPeople();
    final debts = await getDebts();
    final payments = await getPayments();

    final paymentsByDebt = <String, List<Payment>>{};
    for (final payment in payments) {
      paymentsByDebt.putIfAbsent(payment.debtId, () => []).add(payment);
    }

    final debtsByPerson = <String, List<DebtWithPayments>>{};
    for (final debt in debts) {
      final debtPayments = paymentsByDebt[debt.id] ?? const <Payment>[];
      debtsByPerson
          .putIfAbsent(debt.personId, () => [])
          .add(DebtWithPayments(debt: debt, payments: debtPayments));
    }

    return people
        .map(
          (person) => PersonOverview(
            person: person,
            debts: debtsByPerson[person.id] ?? const <DebtWithPayments>[],
          ),
        )
        .toList();
  }

  // ---- Backup & Restore ----

  Future<BackupSnapshot> exportSnapshot() async {
    final people = await getPeople();
    final debts = await getDebts();
    final payments = await getPayments();

    return BackupSnapshot(
      version: BackupSnapshot.currentVersion,
      exportedAt: DateTime.now(),
      people: people,
      debts: debts,
      payments: payments,
    );
  }

  /// Replaces local data atomically with the contents of [snapshot].
  Future<void> importSnapshot(BackupSnapshot snapshot) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('payments');
      await txn.delete('debts');
      await txn.delete('people');

      for (final person in snapshot.people) {
        await txn.insert(
          'people',
          person.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final debt in snapshot.debts) {
        await txn.insert(
          'debts',
          debt.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final payment in snapshot.payments) {
        await txn.insert(
          'payments',
          payment.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
