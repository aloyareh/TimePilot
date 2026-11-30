import 'package:get/get.dart';

import '../../core/currency/currency_service.dart';

/// Controller GetX untuk memuat dan menyimpan kurs mata uang (HTTP Request + cache Hive).
class CurrencyController extends GetxController {
  CurrencyController({CurrencyService? service})
    : _service = service ?? Get.find<CurrencyService>();

  final CurrencyService _service;

  final rates = Rxn<RateTable>();
  final isLoading = false.obs;
  final error = RxnString();

  @override
  void onInit() {
    super.onInit();
    loadRates();
  }

  Future<void> loadRates({bool forceRefresh = false}) async {
    isLoading.value = true;
    error.value = null;
    try {
      rates.value = await _service.getRates(forceRefresh: forceRefresh);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }
}
