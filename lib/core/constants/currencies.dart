class CurrencyCode {
  static const String usd = 'USD';
  static const String gbp = 'GBP';
  static const String eur = 'EUR';
  static const String ngn = 'NGN';
  static const String cad = 'CAD';
  static const String aud = 'AUD';
  static const String jpy = 'JPY';
  static const String aed = 'AED';
  static const String chf = 'CHF';
  static const String zar = 'ZAR';

  // Expanded set (Task 1)
  static const String ghs = 'GHS';
  static const String kes = 'KES';
  static const String egp = 'EGP';
  static const String etb = 'ETB';
  static const String tzs = 'TZS';
  static const String ugx = 'UGX';
  static const String inr = 'INR';
  static const String brl = 'BRL';
  static const String sgd = 'SGD';
  static const String mxn = 'MXN';
  static const String sar = 'SAR';
  static const String qar = 'QAR';
  static const String myr = 'MYR';
  static const String pkr = 'PKR';
  static const String cny = 'CNY';
}

class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;
  final String flag;

  const CurrencyInfo({
    required this.code,
    required this.symbol,
    required this.name,
    this.flag = '',
  });
}

const List<CurrencyInfo> supportedCurrencies = [
  CurrencyInfo(code: 'USD', symbol: '\$', name: 'US Dollar', flag: '🇺🇸'),
  CurrencyInfo(code: 'GBP', symbol: '£', name: 'British Pound', flag: '🇬🇧'),
  CurrencyInfo(code: 'EUR', symbol: '€', name: 'Euro', flag: '🇪🇺'),
  CurrencyInfo(code: 'NGN', symbol: '₦', name: 'Nigerian Naira', flag: '🇳🇬'),
  CurrencyInfo(code: 'CAD', symbol: 'C\$', name: 'Canadian Dollar', flag: '🇨🇦'),
  CurrencyInfo(code: 'AUD', symbol: 'A\$', name: 'Australian Dollar', flag: '🇦🇺'),
  CurrencyInfo(code: 'JPY', symbol: '¥', name: 'Japanese Yen', flag: '🇯🇵'),
  CurrencyInfo(code: 'AED', symbol: 'د.إ', name: 'UAE Dirham', flag: '🇦🇪'),
  CurrencyInfo(code: 'CHF', symbol: 'Fr', name: 'Swiss Franc', flag: '🇨🇭'),
  CurrencyInfo(code: 'ZAR', symbol: 'R', name: 'South African Rand', flag: '🇿🇦'),

  // Task 1 (expanded currency set)
  CurrencyInfo(code: 'GHS', symbol: '₵', name: 'Ghana Cedi', flag: '🇬🇭'),
  CurrencyInfo(code: 'KES', symbol: 'KSh', name: 'Kenyan Shilling', flag: '🇰🇪'),
  CurrencyInfo(code: 'EGP', symbol: 'E£', name: 'Egyptian Pound', flag: '🇪🇬'),
  CurrencyInfo(code: 'ETB', symbol: 'Br', name: 'Ethiopian Birr', flag: '🇪🇹'),
  CurrencyInfo(code: 'TZS', symbol: 'TSh', name: 'Tanzanian Shilling', flag: '🇹🇿'),
  CurrencyInfo(code: 'UGX', symbol: 'USh', name: 'Ugandan Shilling', flag: '🇺🇬'),
  CurrencyInfo(code: 'INR', symbol: '₹', name: 'Indian Rupee', flag: '🇮🇳'),
  CurrencyInfo(code: 'BRL', symbol: 'R\$', name: 'Brazilian Real', flag: '🇧🇷'),
  CurrencyInfo(code: 'SGD', symbol: 'S\$', name: 'Singapore Dollar', flag: '🇸🇬'),
  CurrencyInfo(code: 'MXN', symbol: 'MX\$', name: 'Mexican Peso', flag: '🇲🇽'),
  CurrencyInfo(code: 'SAR', symbol: 'SR', name: 'Saudi Riyal', flag: '🇸🇦'),
  CurrencyInfo(code: 'QAR', symbol: 'QR', name: 'Qatari Riyal', flag: '🇶🇦'),
  CurrencyInfo(code: 'MYR', symbol: 'RM', name: 'Malaysian Ringgit', flag: '🇲🇾'),
  CurrencyInfo(code: 'PKR', symbol: '₨', name: 'Pakistani Rupee', flag: '🇵🇰'),
  CurrencyInfo(code: 'CNY', symbol: '¥', name: 'Chinese Yuan', flag: '🇨🇳'),
];
