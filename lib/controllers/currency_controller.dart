import 'package:get/get.dart';
import '../core/utils/currency_config.dart';
import '../data/remote/currency_api_service.dart';

enum UiStatus { idle, loading, success, error }

/// Controller GetX untuk kurs mata uang REST API (Modul 08 & Modul 09).
class CurrencyController extends GetxController {
  final CurrencyApiService _apiService;

  CurrencyController({CurrencyApiService? apiService})
      : _apiService = apiService ?? CurrencyApiService();

  final Rx<UiStatus> _status = UiStatus.idle.obs;
  UiStatus get status => _status.value;

  final Rxn<CurrencyResponse> _response = Rxn<CurrencyResponse>();
  CurrencyResponse? get response => _response.value;

  final RxnString _errorMessage = RxnString();
  String? get errorMessage => _errorMessage.value;

  @override
  void onInit() {
    super.onInit();
    fetchRates();
  }

  Future<void> fetchRates([String base = 'USD']) async {
    _status.value = UiStatus.loading;
    _errorMessage.value = null;

    try {
      final res = await _apiService.getExchangeRates(base);
      CurrencyConfig.instance.updateRates(res.rates);
      _response.value = res;
      _status.value = UiStatus.success;
    } catch (e) {
      _errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      _status.value = UiStatus.error;
    }
  }
}
