import 'dart:async';
import 'package:kasku_flutter/data/local/kasku_local_data_source.dart';
import 'package:kasku_flutter/data/remote/supabase_auth_service.dart';
import 'package:kasku_flutter/data/remote/supabase_remote_data_source.dart';
import 'package:kasku_flutter/models/transaction_models.dart';
import 'package:kasku_flutter/models/user_profile.dart';

/// Fake Local Data Source (in-memory) untuk pengujian unit & repository tanpa SQLite asli.
class FakeKasKuLocalDataSource implements KasKuLocalDataSource {
  final List<CategoryModel> categoriesStore = [
    const CategoryModel(
      id: 1,
      name: 'Makanan & Minuman',
      iconName: 'restaurant',
      colorHex: 0xFFF59E0B,
      type: TransactionType.expense,
    ),
    const CategoryModel(
      id: 2,
      name: 'Gaji & Pendapatan',
      iconName: 'payments',
      colorHex: 0xFF059669,
      type: TransactionType.income,
    ),
  ];
  final List<AccountModel> accountsStore = [
    const AccountModel(
      id: 1,
      name: 'Bank BCA',
      type: 'BANK',
      balance: 1000000,
      iconName: 'account_balance',
    ),
  ];
  final List<TransactionModel> transactionsStore = [];

  int _nextId = 10;

  @override
  Future<void> ensureDefaultData() async {}

  @override
  Future<List<TransactionModel>> getTransactions() async =>
      List.unmodifiable(transactionsStore);

  @override
  Future<List<CategoryModel>> getCategories() async =>
      List.unmodifiable(categoriesStore);

  @override
  Future<List<AccountModel>> getAccounts() async =>
      List.unmodifiable(accountsStore);

  @override
  Future<int> insertTransactionAndUpdateBalance(
    TransactionModel transaction,
  ) async {
    final id = transaction.id > 0 ? transaction.id : ++_nextId;
    transactionsStore.insert(0, transaction.copyWith(id: id));

    final idx = accountsStore.indexWhere((a) => a.id == transaction.accountId);
    if (idx != -1) {
      final delta = transaction.type == TransactionType.income
          ? transaction.amount
          : -transaction.amount;
      final curr = accountsStore[idx];
      accountsStore[idx] = curr.copyWith(balance: curr.balance + delta);
    }
    return id;
  }

  @override
  Future<void> deleteTransactionAndRevertBalance(
    TransactionModel transaction,
  ) async {
    transactionsStore.removeWhere((t) => t.id == transaction.id);
    final idx = accountsStore.indexWhere((a) => a.id == transaction.accountId);
    if (idx != -1) {
      final delta = transaction.type == TransactionType.income
          ? -transaction.amount
          : transaction.amount;
      final curr = accountsStore[idx];
      accountsStore[idx] = curr.copyWith(balance: curr.balance + delta);
    }
  }

  @override
  Future<int> insertCategory(CategoryModel category) async {
    final id = category.id > 0 ? category.id : ++_nextId;
    categoriesStore.add(CategoryModel(
      id: id,
      name: category.name,
      iconName: category.iconName,
      colorHex: category.colorHex,
      type: category.type,
    ));
    return id;
  }

  @override
  Future<int> insertAccount(AccountModel account) async {
    final id = account.id > 0 ? account.id : ++_nextId;
    accountsStore.add(account.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateAccount(AccountModel account) async {
    final idx = accountsStore.indexWhere((a) => a.id == account.id);
    if (idx != -1) {
      accountsStore[idx] = account;
    }
  }

  @override
  Future<void> deleteAccount(AccountModel account) async {
    accountsStore.removeWhere((a) => a.id == account.id);
  }

  @override
  Future<void> replaceCache({
    required List<CategoryModel> categories,
    required List<AccountModel> accounts,
    required List<TransactionModel> transactions,
  }) async {
    if (categories.isNotEmpty) {
      categoriesStore
        ..clear()
        ..addAll(categories);
    }
    accountsStore
      ..clear()
      ..addAll(accounts);
    transactionsStore
      ..clear()
      ..addAll(transactions);
  }

  @override
  Future<void> clearUserCache() async {
    transactionsStore.clear();
    accountsStore.clear();
  }
}

/// Fake Remote Data Source (simulasi Supabase online & error offline).
class FakeKasKuRemoteDataSource implements KasKuRemoteDataSource {
  bool online;
  bool shouldThrowOnFetch;

  final List<CategoryModel> remoteCategories = [];
  final List<AccountModel> remoteAccounts = [];
  final List<TransactionModel> remoteTransactions = [];
  int _nextRemoteId = 100;

  FakeKasKuRemoteDataSource({
    this.online = true,
    this.shouldThrowOnFetch = false,
  });

  @override
  bool get isAvailable => online;

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    if (shouldThrowOnFetch) throw Exception('Network timeout');
    return List.unmodifiable(remoteCategories);
  }

  @override
  Future<List<AccountModel>> fetchAccounts() async {
    if (shouldThrowOnFetch) throw Exception('Network timeout');
    return List.unmodifiable(remoteAccounts);
  }

  @override
  Future<List<TransactionModel>> fetchTransactions() async {
    if (shouldThrowOnFetch) throw Exception('Network timeout');
    return List.unmodifiable(remoteTransactions);
  }

  @override
  Future<CategoryModel> createCategory(CategoryModel category) async {
    final created = CategoryModel(
      id: ++_nextRemoteId,
      name: category.name,
      iconName: category.iconName,
      colorHex: category.colorHex,
      type: category.type,
    );
    remoteCategories.add(created);
    return created;
  }

  @override
  Future<AccountModel> createAccount(AccountModel account) async {
    final created = account.copyWith(id: ++_nextRemoteId);
    remoteAccounts.add(created);
    return created;
  }

  @override
  Future<void> updateAccount(AccountModel account) async {
    final idx = remoteAccounts.indexWhere((a) => a.id == account.id);
    if (idx != -1) remoteAccounts[idx] = account;
  }

  @override
  Future<void> deleteAccount(int id) async {
    remoteAccounts.removeWhere((a) => a.id == id);
  }

  @override
  Future<TransactionModel> createTransaction(TransactionModel transaction) async {
    final created = transaction.copyWith(id: ++_nextRemoteId);
    remoteTransactions.insert(0, created);
    return created;
  }

  @override
  Future<void> deleteTransaction(int id) async {
    remoteTransactions.removeWhere((t) => t.id == id);
  }
}

/// Fake Auth Service untuk unit test AuthController & widget test Login/Register.
class FakeAuthService implements AuthService {
  final bool remoteEnabled;
  UserProfile? _current;
  final _ctrl = StreamController<UserProfile?>.broadcast();
  bool shouldFailLogin = false;

  FakeAuthService({this.remoteEnabled = true, UserProfile? initialUser})
      : _current = initialUser;

  @override
  bool get isRemoteEnabled => remoteEnabled;

  @override
  UserProfile? get currentUser => _current;

  @override
  Stream<UserProfile?> get authStateChanges => _ctrl.stream;

  @override
  Future<void> restoreSession() async {
    _ctrl.add(_current);
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    if (shouldFailLogin || password != '123456') {
      throw Exception('Email atau kata sandi salah.');
    }
    _current = UserProfile(
      id: 'fake-uid-1',
      email: email,
      fullName: 'Mahasiswa UNSOED',
    );
    _ctrl.add(_current);
    return _current!;
  }

  @override
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _current = UserProfile(
      id: 'fake-uid-2',
      email: email,
      fullName: fullName,
    );
    _ctrl.add(_current);
    return _current!;
  }

  @override
  Future<UserProfile> enterOfflineDemoMode() async {
    _current = const UserProfile(
      id: 'local-demo',
      email: 'offline@kasku.local',
      fullName: 'Demo Lokal',
      isLocalDemo: true,
    );
    _ctrl.add(_current);
    return _current!;
  }

  @override
  Future<void> logout() async {
    _current = null;
    _ctrl.add(null);
  }

  void dispose() {
    _ctrl.close();
  }
}
