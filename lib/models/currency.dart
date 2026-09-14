class CurrencyCode {
  final String value;

  const CurrencyCode(this.value);

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      other is CurrencyCode && other.value == value;

  @override
  int get hashCode => value.hashCode;
}
