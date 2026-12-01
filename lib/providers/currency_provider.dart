import 'package:flutter/foundation.dart';
import '../../core/utils/currency_config.dart';
import '../../data/remote/currency_api_service.dart';

enum UiStatus { idle, loading, success, error }

class CurrencyProvider extends ChangeNotifier {
  final CurrencyApiService _apiService = CurrencyApiService();

  UiStatus _status = UiStatus.idle;
  UiStatus get status => _status;

  CurrencyResponse? _response;
  CurrencyResponse? get response => _response;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  CurrencyProvider() {
    fetchRates();
  }

  Future<void> fetchRates([String base = 'USD']) async {
    _status = UiStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.getExchangeRates(base);
      CurrencyConfig.instance.updateRates(res.rates);
      _response = res;
      _status = UiStatus.success;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = UiStatus.error;
    }
    notifyListeners();
  }
}
