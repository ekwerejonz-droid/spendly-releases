import 'expense_category.dart';

class Budget {
  final String userId;
  final ExpenseCategoryId categoryId;

  /// Monthly budget amount stored in the user's base currency.
  final double monthlyAmount;

  final DateTime updatedAt;

  const Budget({
    required this.userId,
    required this.categoryId,
    required this.monthlyAmount,
    required this.updatedAt,
  });

  Budget copyWith({
    String? userId,
    ExpenseCategoryId? categoryId,
    double? monthlyAmount,
    DateTime? updatedAt,
  }) {
    return Budget(
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      monthlyAmount: monthlyAmount ?? this.monthlyAmount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'categoryId': categoryId.key,
      'monthlyAmount': monthlyAmount,
      'updatedAtEpochMs': updatedAt.millisecondsSinceEpoch,
    };
  }

  static Budget fromMap(Map<String, dynamic> map) {
    final updatedAtEpochMs =
        (map['updatedAtEpochMs'] as num?)?.toInt() ?? 0;

    return Budget(
      userId: (map['userId'] as String?) ?? '',
      categoryId:
          ExpenseCategoryIdX.fromKey((map['categoryId'] as String?) ?? 'other'),
      monthlyAmount: (map['monthlyAmount'] as num?)?.toDouble() ?? 0,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtEpochMs),
    );
  }
}
