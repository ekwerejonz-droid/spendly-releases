import 'expense_category.dart';
import 'mood.dart';

class Expense {
  final String id;
  final String userId;

  final double amount;
  final String currencyCode;
  final ExpenseCategoryId categoryId;
  final String description;

  final DateTime date;

  /// Optional emotional context for the purchase, as a [Mood] key.
  ///
  /// Null means the user skipped mood tagging — the feature is entirely
  /// optional, so null must stay a first-class value everywhere downstream.
  final String? mood;

  /// Optional receipt photo. When using Firebase Storage, store a download
  /// URL in [receiptUrl]. When offline/local, it can be a local file path.
  final String? receiptUrl;

  /// When the expense was created/updated by the app.
  final DateTime updatedAt;

  const Expense({
    required this.id,
    required this.userId,
    required this.amount,
    required this.currencyCode,
    required this.categoryId,
    required this.description,
    required this.date,
    this.mood,
    this.receiptUrl,
    required this.updatedAt,
  });

  /// The parsed [Mood], or null when untagged or the stored key is unknown.
  Mood? get moodValue => MoodX.fromKey(mood);

  Expense copyWith({
    String? id,
    String? userId,
    double? amount,
    String? currencyCode,
    ExpenseCategoryId? categoryId,
    String? description,
    DateTime? date,
    String? mood,
    String? receiptUrl,
    DateTime? updatedAt,
    bool clearMood = false,
  }) {
    return Expense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      date: date ?? this.date,
      // `mood ?? this.mood` alone could never clear a tag, so removal is
      // expressed explicitly via [clearMood].
      mood: clearMood ? null : (mood ?? this.mood),
      receiptUrl: receiptUrl ?? this.receiptUrl,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'currencyCode': currencyCode,
      'categoryId': categoryId.key,
      'description': description,
      'dateEpochMs': date.millisecondsSinceEpoch,
      'mood': mood, // null when the user did not tag a mood
      'receiptUrl': receiptUrl,
      'updatedAtEpochMs': updatedAt.millisecondsSinceEpoch,
    };
  }

  static Expense fromMap(Map<String, dynamic> map) {
    final updatedAtEpochMs =
        (map['updatedAtEpochMs'] as num?)?.toInt() ?? 0;
    final dateEpochMs = (map['dateEpochMs'] as num?)?.toInt() ?? 0;

    return Expense(
      id: (map['id'] as String?) ?? '',
      userId: (map['userId'] as String?) ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      currencyCode: (map['currencyCode'] as String?) ?? 'USD',
      categoryId:
          ExpenseCategoryIdX.fromKey((map['categoryId'] as String?) ?? 'other'),
      description: (map['description'] as String?) ?? '',
      date: DateTime.fromMillisecondsSinceEpoch(dateEpochMs),
      mood: map['mood'] as String?, // null for untagged or legacy expenses
      receiptUrl: map['receiptUrl'] as String?,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(updatedAtEpochMs),
    );
  }
}
