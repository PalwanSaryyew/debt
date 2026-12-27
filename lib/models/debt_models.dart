import 'dart:convert';

enum DebtType {
  /// Someone owes money to the user (Alacak / Bana Borçlu).
  lent,

  /// The user owes money to someone else (Borç / Ben Borçluyum).
  borrowed,
}

extension DebtTypeX on DebtType {
  String get dbValue => this == DebtType.lent ? 'lent' : 'borrowed';

  static DebtType fromDb(String value) {
    return value == 'borrowed' ? DebtType.borrowed : DebtType.lent;
  }
}

class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
  });

  final String code;
  final String symbol;
  final String name;
}

const List<CurrencyOption> supportedCurrencies = [
  CurrencyOption(code: 'TMT', symbol: 'TMT', name: 'Türkmen manady'),
  CurrencyOption(code: 'USD', symbol: '\$', name: 'US Dollar'),
  CurrencyOption(code: 'TRY', symbol: '₺', name: 'Türk Lirası'),
  CurrencyOption(code: 'RUB', symbol: '₽', name: 'Российский рубль'),
  CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
];

String currencySymbolFor(String code) {
  for (final option in supportedCurrencies) {
    if (option.code == code) return option.symbol;
  }
  return code;
}

class Person {
  const Person({
    required this.id,
    required this.name,
    this.phone,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? phone;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  Person copyWith({
    String? id,
    String? name,
    String? phone,
    bool clearPhone = false,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Person(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: clearPhone ? null : (phone ?? this.phone),
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'note': note,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      id: map['id'] as String,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
    );
  }
}

class DebtRecord {
  const DebtRecord({
    required this.id,
    required this.personId,
    required this.type,
    required this.amount,
    required this.currency,
    this.note,
    this.dueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final DebtType type;
  final double amount;
  final String currency;
  final String? note;
  final DateTime? dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  DebtRecord copyWith({
    String? id,
    String? personId,
    DebtType? type,
    double? amount,
    String? currency,
    String? note,
    bool clearNote = false,
    DateTime? dueDate,
    bool clearDueDate = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DebtRecord(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      note: clearNote ? null : (note ?? this.note),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'person_id': personId,
      'type': type.dbValue,
      'amount': amount,
      'currency': currency,
      'note': note,
      'due_date': dueDate?.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory DebtRecord.fromMap(Map<String, dynamic> map) {
    return DebtRecord(
      id: map['id'] as String,
      personId: map['person_id'] as String,
      type: DebtTypeX.fromDb(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      currency: map['currency'] as String,
      note: map['note'] as String?,
      dueDate: map['due_date'] != null
          ? DateTime.parse(map['due_date'] as String).toLocal()
          : null,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(map['updated_at'] as String).toLocal(),
    );
  }
}

class Payment {
  const Payment({
    required this.id,
    required this.debtId,
    required this.amount,
    this.note,
    required this.paidAt,
    required this.createdAt,
  });

  final String id;
  final String debtId;
  final double amount;
  final String? note;
  final DateTime paidAt;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'debt_id': debtId,
      'amount': amount,
      'note': note,
      'paid_at': paidAt.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as String,
      debtId: map['debt_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      paidAt: DateTime.parse(map['paid_at'] as String).toLocal(),
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}

class DebtWithPayments {
  const DebtWithPayments({
    required this.debt,
    required this.payments,
  });

  final DebtRecord debt;
  final List<Payment> payments;

  double get paidAmount =>
      payments.fold<double>(0, (sum, payment) => sum + payment.amount);

  double get remainingAmount {
    final remaining = debt.amount - paidAmount;
    return remaining <= 0.005 ? 0 : remaining;
  }

  bool get isSettled => remainingAmount <= 0.005;

  double get progress {
    if (debt.amount <= 0) return 1.0;
    return (paidAmount / debt.amount).clamp(0.0, 1.0);
  }

  bool get isOverdue {
    if (isSettled || debt.dueDate == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      debt.dueDate!.year,
      debt.dueDate!.month,
      debt.dueDate!.day,
    );
    return due.isBefore(today);
  }
}

class CurrencyTotals {
  const CurrencyTotals({
    required this.currency,
    required this.lentRemaining,
    required this.borrowedRemaining,
  });

  final String currency;
  final double lentRemaining;
  final double borrowedRemaining;

  /// Positive means others owe the user more; negative means the user owes more.
  double get netBalance => lentRemaining - borrowedRemaining;
}

class DebtPaymentAllocation {
  const DebtPaymentAllocation({
    required this.item,
    required this.allocatedAmount,
  });

  final DebtWithPayments item;
  final double allocatedAmount;

  double get remainingAfter {
    final left = item.remainingAmount - allocatedAmount;
    return left <= 0.005 ? 0 : left;
  }

  bool get willSettle => remainingAfter <= 0.005;
}

class PersonOverview {
  const PersonOverview({
    required this.person,
    required this.debts,
  });

  final Person person;
  final List<DebtWithPayments> debts;

  int get activeDebtsCount => debts.where((d) => !d.isSettled).length;

  bool get hasAnyOverdue => debts.any((d) => d.isOverdue);

  bool get isAllSettled => debts.isNotEmpty && activeDebtsCount == 0;

  Map<String, CurrencyTotals> get totalsByCurrency {
    final map = <String, CurrencyTotals>{};
    for (final item in debts) {
      final code = item.debt.currency;
      final existing = map[code];
      final lentAdd =
          item.debt.type == DebtType.lent ? item.remainingAmount : 0.0;
      final borrowedAdd =
          item.debt.type == DebtType.borrowed ? item.remainingAmount : 0.0;
      map[code] = CurrencyTotals(
        currency: code,
        lentRemaining: (existing?.lentRemaining ?? 0) + lentAdd,
        borrowedRemaining: (existing?.borrowedRemaining ?? 0) + borrowedAdd,
      );
    }
    return map;
  }

  bool get hasPositiveReceivable =>
      totalsByCurrency.values.any((t) => t.netBalance > 0.005);

  bool get hasNegativeDebt =>
      totalsByCurrency.values.any((t) => t.netBalance < -0.005);

  List<DebtType> get openDebtTypes {
    final types = <DebtType>[];
    if (debts.any((d) => !d.isSettled && d.debt.type == DebtType.lent)) {
      types.add(DebtType.lent);
    }
    if (debts.any((d) => !d.isSettled && d.debt.type == DebtType.borrowed)) {
      types.add(DebtType.borrowed);
    }
    return types;
  }

  List<String> openCurrenciesFor(DebtType type) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in debts) {
      if (!item.isSettled &&
          item.debt.type == type &&
          seen.add(item.debt.currency)) {
        result.add(item.debt.currency);
      }
    }
    return result;
  }

  /// Open debts of [type] and [currency], ordered oldest-first (FIFO) for
  /// sequential person-level payment allocation.
  List<DebtWithPayments> openDebtsFor({
    required DebtType type,
    required String currency,
  }) {
    final open = debts
        .where(
          (d) =>
              !d.isSettled &&
              d.debt.type == type &&
              d.debt.currency == currency,
        )
        .toList();
    open.sort((a, b) {
      final byDate = a.debt.createdAt.compareTo(b.debt.createdAt);
      if (byDate != 0) return byDate;
      return a.debt.id.compareTo(b.debt.id);
    });
    return open;
  }

  double totalRemainingFor({
    required DebtType type,
    required String currency,
  }) {
    return openDebtsFor(type: type, currency: currency)
        .fold<double>(0, (sum, item) => sum + item.remainingAmount);
  }

  /// Plans how a person-level [amount] payment is distributed across open
  /// debts of [type] and [currency], oldest first.
  List<DebtPaymentAllocation> planPaymentAllocation({
    required DebtType type,
    required String currency,
    required double amount,
  }) {
    if (amount <= 0.005) return const [];

    final openDebts = openDebtsFor(type: type, currency: currency);
    final allocations = <DebtPaymentAllocation>[];
    var remainingToAllocate = amount;

    for (final item in openDebts) {
      if (remainingToAllocate <= 0.005) break;
      final debtRemaining = item.remainingAmount;
      if (debtRemaining <= 0.005) continue;

      final isFullSettle = remainingToAllocate >= debtRemaining - 0.005;
      final allocated = isFullSettle
          ? debtRemaining
          : (remainingToAllocate * 100).round() / 100.0;
      if (allocated <= 0.005) break;

      allocations.add(
        DebtPaymentAllocation(
          item: item,
          allocatedAmount: allocated,
        ),
      );
      remainingToAllocate =
          ((remainingToAllocate - allocated) * 100).round() / 100.0;
    }

    return allocations;
  }
}

class BackupSnapshot {
  const BackupSnapshot({
    required this.version,
    required this.exportedAt,
    required this.people,
    required this.debts,
    required this.payments,
  });

  static const int currentVersion = 1;

  final int version;
  final DateTime exportedAt;
  final List<Person> people;
  final List<DebtRecord> debts;
  final List<Payment> payments;

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'exported_at': exportedAt.toUtc().toIso8601String(),
      'people': people.map((p) => p.toMap()).toList(),
      'debts': debts.map((d) => d.toMap()).toList(),
      'payments': payments.map((p) => p.toMap()).toList(),
    };
  }

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory BackupSnapshot.fromJson(Map<String, dynamic> json) {
    final peopleList = (json['people'] as List<dynamic>? ?? const [])
        .map((e) => Person.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final debtsList = (json['debts'] as List<dynamic>? ?? const [])
        .map((e) => DebtRecord.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final paymentsList = (json['payments'] as List<dynamic>? ?? const [])
        .map((e) => Payment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    return BackupSnapshot(
      version: (json['version'] as num?)?.toInt() ?? currentVersion,
      exportedAt: json['exported_at'] != null
          ? DateTime.parse(json['exported_at'] as String).toLocal()
          : DateTime.now(),
      people: peopleList,
      debts: debtsList,
      payments: paymentsList,
    );
  }

  factory BackupSnapshot.fromJsonString(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return BackupSnapshot.fromJson(decoded);
  }
}
