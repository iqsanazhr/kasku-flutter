import 'package:get/get.dart';
import 'package:intl/intl.dart';

class CurrencyOption {
  final String code;
  final String name;
  final String symbol;

  const CurrencyOption({
    required this.code,
    required this.name,
    required this.symbol,
  });
}

class CurrencyConfig {
  static final CurrencyConfig instance = CurrencyConfig._internal();
  CurrencyConfig._internal();

  final RxString _currentCurrency = 'IDR'.obs;
  String get currentCurrency => _currentCurrency.value;

  final RxMap<String, double> _exchangeRatesFromUsd = <String, double>{
    'USD': 1.0,
    'IDR': 16250.0,
    'EUR': 0.92,
    'SGD': 1.34,
    'MYR': 4.45,
    'JPY': 152.0,
    'GBP': 0.78,
    'AUD': 1.52,
    'SAR': 3.75,
  }.obs;

  Map<String, double> get exchangeRatesFromUsd =>
      Map.unmodifiable(_exchangeRatesFromUsd);

  static const List<CurrencyOption> supportedCurrencies = [
    CurrencyOption(code: 'IDR', name: 'Rupiah Indonesia', symbol: 'Rp'),
    CurrencyOption(code: 'USD', name: 'US Dollar', symbol: '\$'),
    CurrencyOption(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyOption(code: 'SGD', name: 'Singapore Dollar', symbol: 'S\$'),
    CurrencyOption(code: 'MYR', name: 'Ringgit Malaysia', symbol: 'RM'),
    CurrencyOption(code: 'JPY', name: 'Japanese Yen', symbol: '¥'),
    CurrencyOption(code: 'GBP', name: 'British Pound', symbol: '£'),
    CurrencyOption(code: 'AUD', name: 'Australian Dollar', symbol: 'A\$'),
    CurrencyOption(code: 'SAR', name: 'Saudi Riyal', symbol: 'SR'),
  ];

  void setCurrentCurrency(String code) {
    final normalized = code.trim().toUpperCase();
    if (_currentCurrency.value != normalized && normalized.isNotEmpty) {
      _currentCurrency.value = normalized;
    }
  }

  void updateRates(Map<String, double> rates) {
    if (rates.isNotEmpty) {
      final updated = Map<String, double>.from(_exchangeRatesFromUsd);
      rates.forEach((k, v) {
        if (v > 0) updated[k.toUpperCase()] = v;
      });
      _exchangeRatesFromUsd.assignAll(updated);
    }
  }

  String getSymbol([String? code]) {
    final c = (code ?? _currentCurrency.value).toUpperCase();
    switch (c) {
      case 'IDR':
        return 'Rp ';
      case 'USD':
        return '\$ ';
      case 'EUR':
        return '€ ';
      case 'SGD':
        return 'S\$ ';
      case 'MYR':
        return 'RM ';
      case 'JPY':
        return '¥ ';
      case 'GBP':
        return '£ ';
      case 'AUD':
        return 'A\$ ';
      case 'SAR':
        return 'SR ';
      default:
        return '$c ';
    }
  }

  String getRatesTableSummary() {
    final idr = _exchangeRatesFromUsd['IDR'] ?? 16250.0;
    final eur = _exchangeRatesFromUsd['EUR'] ?? 0.92;
    final sgd = _exchangeRatesFromUsd['SGD'] ?? 1.34;
    final myr = _exchangeRatesFromUsd['MYR'] ?? 4.45;
    final jpy = _exchangeRatesFromUsd['JPY'] ?? 152.0;
    final gbp = _exchangeRatesFromUsd['GBP'] ?? 0.78;
    return '1 USD = Rp $idr IDR | 1 USD = €$eur EUR | 1 USD = S\$$sgd SGD | 1 USD = RM$myr MYR | 1 USD = ¥$jpy JPY | 1 USD = £$gbp GBP';
  }

  double convertFromIdr(double amountInIdr, [String? targetCurrency]) {
    final target = (targetCurrency ?? _currentCurrency.value).toUpperCase();
    if (target == 'IDR') return amountInIdr;
    final idrPerUsd = _exchangeRatesFromUsd['IDR'] ?? 16250.0;
    if (idrPerUsd <= 0.0) return amountInIdr;
    final amountInUsd = amountInIdr / idrPerUsd;
    final targetRate = _exchangeRatesFromUsd[target] ?? 1.0;
    return amountInUsd * targetRate;
  }

  double convertToIdr(double amountInCurrency, [String? sourceCurrency]) {
    final source = (sourceCurrency ?? _currentCurrency.value).toUpperCase();
    if (source == 'IDR') return amountInCurrency;
    final idrPerUsd = _exchangeRatesFromUsd['IDR'] ?? 16250.0;
    final sourceRate = _exchangeRatesFromUsd[source] ?? 1.0;
    if (sourceRate <= 0.0) return amountInCurrency;
    final amountInUsd = amountInCurrency / sourceRate;
    return amountInUsd * idrPerUsd;
  }
}

String formatRupiah(
  double amount, {
  bool withPrefix = true,
  String? currencyCode,
  bool alreadyConverted = false,
}) {
  final cfg = CurrencyConfig.instance;
  final code = (currencyCode ?? cfg.currentCurrency).toUpperCase();
  final finalAmount = (alreadyConverted || (currencyCode != null && code == 'IDR'))
      ? amount
      : cfg.convertFromIdr(amount, code);

  final isZeroDecimal = code == 'IDR' || code == 'JPY';
  final locale = switch (code) {
    'IDR' => 'id_ID',
    'USD' => 'en_US',
    'EUR' => 'de_DE',
    'SGD' => 'en_SG',
    'MYR' => 'ms_MY',
    'JPY' => 'ja_JP',
    'GBP' => 'en_GB',
    'AUD' => 'en_AU',
    'SAR' => 'ar_SA',
    _ => 'en_US',
  };

  final formatter = NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: isZeroDecimal ? 0 : 2,
  );
  final formattedNumber = formatter.format(finalAmount);
  return withPrefix ? '${cfg.getSymbol(code)}$formattedNumber' : formattedNumber;
}

String formatCurrency(
  double amount, {
  bool withPrefix = true,
  String? currencyCode,
  bool alreadyConverted = false,
}) {
  return formatRupiah(
    amount,
    withPrefix: withPrefix,
    currencyCode: currencyCode,
    alreadyConverted: alreadyConverted,
  );
}
