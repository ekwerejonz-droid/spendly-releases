enum IncomeType {
  salary,
  freelance,
  business,
  cashGift,
  investment,
  other,
}

extension IncomeTypeX on IncomeType {
  String get label => switch (this) {
        IncomeType.salary => 'Salary / Wages',
        IncomeType.freelance => 'Freelance',
        IncomeType.business => 'Business',
        IncomeType.cashGift => 'Cash Gift',
        IncomeType.investment => 'Investment Returns',
        IncomeType.other => 'Other Income',
      };

  String get icon => switch (this) {
        IncomeType.salary => '💼',
        IncomeType.freelance => '💻',
        IncomeType.business => '🏢',
        IncomeType.cashGift => '🎁',
        IncomeType.investment => '📈',
        IncomeType.other => '💰',
      };
}

class IncomeEntry {
  final String id;
  final double amount;
  final String currencyCode;
  final IncomeType type;
  final String description;
  final DateTime date;
  final String userId;

  const IncomeEntry({
    required this.id,
    required this.amount,
    required this.currencyCode,
    required this.type,
    required this.description,
    required this.date,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'currencyCode': currencyCode,
      'type': type.name,
      'description': description,
      'dateEpochMs': date.millisecondsSinceEpoch,
      'userId': userId,
    };
  }

  static IncomeEntry fromMap(Map<String, dynamic> map) {
    return IncomeEntry(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      currencyCode: map['currencyCode'] as String,
      type: IncomeType.values.byName(map['type'] as String),
      description: map['description'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['dateEpochMs'] as int),
      userId: map['userId'] as String,
    );
  }
}
