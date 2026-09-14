import 'expense_category.dart';

enum RecurrenceInterval {
  weekly,
  monthly,
  yearly,
}

extension RecurrenceIntervalX on RecurrenceInterval {
  String get key => switch (this) {
        RecurrenceInterval.weekly => 'weekly',
        RecurrenceInterval.monthly => 'monthly',
        RecurrenceInterval.yearly => 'yearly',
      };

  static RecurrenceInterval fromKey(String value) {
    return switch (value) {
      'weekly' => RecurrenceInterval.weekly,
      'monthly' => RecurrenceInterval.monthly,
      'yearly' => RecurrenceInterval.yearly,
      _ => RecurrenceInterval.monthly,
    };
  }

  RecurrenceInterval fromKeyOrDefault(String? value) {
    if (value == null) return RecurrenceInterval.monthly;
    return fromKey(value);
  }
}

class RecurringExpense {
  final String id;
  final String userId;

  final double amount;
  final String currencyCode;
  final ExpenseCategoryId categoryId;
  final String description;

  final RecurrenceInterval interval;

  /// The app will create concrete expenses for each due occurrence.
  final DateTime nextDueDate;

  final DateTime updatedAt;

  const RecurringExpense({
    required this.id,
    required this.userId,
    required this.amount,
    required this.currencyCode,
    required this.categoryId,
    required this.description,
    required this.interval,
    required this.nextDueDate,
    required this.updatedAt,
  });

  RecurringExpense copyWith({
    String? id,
    String? userId,
    double? amount,
    String? currencyCode,
    ExpenseCategoryId? categoryId,
    String? description,
    RecurrenceInterval? interval,
    DateTime? nextDueDate,
    DateTime? updatedAt,
  }) {
    return RecurringExpense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      interval: interval ?? this.interval,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  DateTime computeNextDueDate() {
    return switch (interval) {
      RecurrenceInterval.weekly => nextDueDate.add(const Duration(days: 7)),
      RecurrenceInterval.monthly => DateTime(nextDueDate.year,
          nextDueDate.month + 1, nextDueDate.day),
      RecurrenceInterval.yearly => DateTime(nextDueDate.year + 1,
          nextDueDate.month, nextDueDate.day),
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'currencyCode': currencyCode,
      'categoryId': categoryId.key,
      'description': description,
      'interval': interval.key,
      'nextDueDateEpochMs': nextDueDate.millisecondsSinceEpoch,
      'updatedAtEpochMs': updatedAt.millisecondsSinceEpoch,
    };
  }

  static RecurringExpense fromMap(Map<String, dynamic> map) {
    final updatedAtEpochMs =
        (map['updatedAtEpochMs'] as num?)?.toInt() ?? 0;
    final nextDueEpochMs =
        (map['nextDueDateEpochMs'] as num?)?.toInt() ?? 0;

    return RecurringExpense(
      id: (map['id'] as String?) ?? '',
      userId: (map['userId'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currencyCode: (map['currencyCode'] as String?) ?? 'USD',
      categoryId:
          ExpenseCategoryIdX.fromKey((map['categoryId'] as String?) ?? 'other'),
      description: (map['description'] as String?) ?? '',
      interval: RecurrenceIntervalX.fromKey((map['interval'] as String?) ?? 'monthly'),
      nextDueDate: DateTime.fromMillisecondsSinceEpoch(nextDueEpochMs),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtEpochMs),
    );
  }
}
