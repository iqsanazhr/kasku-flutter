import 'dart:convert';
import 'package:http/http.dart' as http;

class CurrencyResponse {
  final String result;
  final String baseCode;
  final String lastUpdateUtc;
  final Map<String, double> rates;

  const CurrencyResponse({
    this.result = '',
    this.baseCode = '',
    this.lastUpdateUtc = '',
    this.rates = const {},
  });

  factory CurrencyResponse.fromJson(Map<String, dynamic> json) {
    final rawRates = json['rates'] as Map<String, dynamic>? ?? {};
    final parsedRates = <String, double>{};
    rawRates.forEach((k, v) {
      if (v is num) parsedRates[k] = v.toDouble();
    });
    return CurrencyResponse(
      result: (json['result'] as String?) ?? '',
      baseCode: (json['base_code'] as String?) ?? '',
      lastUpdateUtc: (json['time_last_update_utc'] as String?) ?? '',
      rates: parsedRates,
    );
  }
}

class CurrencyApiService {
  static const String _baseUrl = 'https://open.er-api.com';

  Future<CurrencyResponse> getExchangeRates([String base = 'USD']) async {
    final uri = Uri.parse('$_baseUrl/v6/latest/$base');
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('HTTP ${response.statusCode}: Gagal memuat kurs mata uang');
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return CurrencyResponse.fromJson(decoded);
  }
}
