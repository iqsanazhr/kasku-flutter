import 'package:get/get.dart';
import '../data/repository/kasku_repository.dart';
import '../models/transaction_models.dart';

/// Controller GetX utama untuk state Transaksi, Kategori, dan Dompet (Pola MVC Modul 08 & 14).
/// Tidak mengimpor `material.dart` — seluruh operasi penyimpanan didelegasikan ke `KasKuRepository`.
class KasKuController extends GetxController {
  final KasKuRepository _repository;

  KasKuController(this._repository);

  final RxList<TransactionModel> _transactions = <TransactionModel>[].obs;
  final RxList<CategoryModel> _categories = <CategoryModel>[].obs;
  final RxList<AccountModel> _accounts = <AccountModel>[].obs;
  final RxBool _isLoading = false.obs;
  final RxBool _isOfflineMode = true.obs;
  final RxBool _initialized = false.obs;
  final RxnString _errorMessage = RxnString();

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<AccountModel> get accounts => List.unmodifiable(_accounts);
  bool get isLoading => _isLoading.value;
  bool get isOfflineMode => _isOfflineMode.value;
  bool get isInitialized => _initialized.value;
  String? get errorMessage => _errorMessage.value;

  double get totalBalance =>
      _accounts.fold<double>(0.0, (sum, acc) => sum + acc.balance);

  Future<void> init({bool syncRemote = true}) async {
    await refreshAll(syncRemote: syncRemote);
    _initialized.value = true;
  }

  Future<void> refreshAll({bool syncRemote = true}) async {
    _isLoading.value = true;
    _errorMessage.value = null;
    try {
      final snapshot = await _repository.loadAll(syncRemote: syncRemote);
      _transactions.assignAll(snapshot.transactions);
      _categories.assignAll(snapshot.categories);
      _accounts.assignAll(snapshot.accounts);
      _isOfflineMode.value = snapshot.fromOfflineCache;
    } catch (e) {
      _errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<int> addTransaction(TransactionModel transaction) async {
    final id = await _repository.addTransaction(transaction);
    await refreshAll(syncRemote: false);
    return id;
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    await _repository.deleteTransaction(transaction);
    await refreshAll(syncRemote: false);
  }

  Future<int> addCategory(CategoryModel category) async {
    final id = await _repository.addCategory(category);
    await refreshAll(syncRemote: false);
    return id;
  }

  Future<int> addAccount(AccountModel account) async {
    final id = await _repository.addAccount(account);
    await refreshAll(syncRemote: false);
    return id;
  }

  Future<void> updateAccount(AccountModel account) async {
    await _repository.updateAccount(account);
    await refreshAll(syncRemote: false);
  }

  Future<void> deleteAccount(AccountModel account) async {
    await _repository.deleteAccount(account);
    await refreshAll(syncRemote: false);
  }

  Future<void> clearLocalCache() async {
    await _repository.clearLocalCache();
    _transactions.clear();
    _accounts.clear();
  }
}
