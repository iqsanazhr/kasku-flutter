import '../../models/transaction_models.dart';
import '../local/kasku_local_data_source.dart';
import '../remote/supabase_remote_data_source.dart';

/// Snapshot data gabungan dari Repository untuk dikonsumsi `KasKuController`.
class KasKuSnapshot {
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;
  final List<AccountModel> accounts;
  final bool fromOfflineCache;

  const KasKuSnapshot({
    required this.transactions,
    required this.categories,
    required this.accounts,
    required this.fromOfflineCache,
  });
}

/// Pola Repository offline-first (Modul 14):
/// - Membaca & menyinkronkan data dari Supabase saat online & terautentikasi.
/// - Otomatis fallback ke cache SQLite lokal saat offline atau belum memakai Supabase.
/// - Bebas dari `ChangeNotifier` / widget Flutter sehingga murni lapisan Data.
class KasKuRepository {
  final KasKuLocalDataSource localDataSource;
  final KasKuRemoteDataSource remoteDataSource;

  KasKuRepository({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  Future<KasKuSnapshot> loadAll({bool syncRemote = true}) async {
    await localDataSource.ensureDefaultData();

    if (syncRemote && remoteDataSource.isAvailable) {
      try {
        final results = await Future.wait([
          remoteDataSource.fetchCategories(),
          remoteDataSource.fetchAccounts(),
          remoteDataSource.fetchTransactions(),
        ]);
        final remoteCategories = results[0] as List<CategoryModel>;
        final remoteAccounts = results[1] as List<AccountModel>;
        final remoteTransactions = results[2] as List<TransactionModel>;

        if (remoteCategories.isNotEmpty ||
            remoteAccounts.isNotEmpty ||
            remoteTransactions.isNotEmpty) {
          await localDataSource.replaceCache(
            categories: remoteCategories,
            accounts: remoteAccounts,
            transactions: remoteTransactions,
          );
        }

        final localCats = await localDataSource.getCategories();
        final localAccs = await localDataSource.getAccounts();
        final localTxs = await localDataSource.getTransactions();

        return KasKuSnapshot(
          transactions: localTxs,
          categories: localCats,
          accounts: localAccs,
          fromOfflineCache: false,
        );
      } catch (_) {
        // Fallback halus ke cache SQLite lokal saat jaringan terputus
      }
    }

    final localTxs = await localDataSource.getTransactions();
    final localCats = await localDataSource.getCategories();
    final localAccs = await localDataSource.getAccounts();

    return KasKuSnapshot(
      transactions: localTxs,
      categories: localCats,
      accounts: localAccs,
      fromOfflineCache: true,
    );
  }

  Future<int> addTransaction(TransactionModel transaction) async {
    var txToCache = transaction;
    if (remoteDataSource.isAvailable) {
      try {
        final remoteCreated = await remoteDataSource.createTransaction(transaction);
        txToCache = remoteCreated;
      } catch (_) {
        // Tetap simpan secara lokal bila offline
      }
    }
    return localDataSource.insertTransactionAndUpdateBalance(txToCache);
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    if (remoteDataSource.isAvailable && transaction.id > 0) {
      try {
        await remoteDataSource.deleteTransaction(transaction.id);
      } catch (_) {}
    }
    await localDataSource.deleteTransactionAndRevertBalance(transaction);
  }

  Future<int> addCategory(CategoryModel category) async {
    var catToCache = category;
    if (remoteDataSource.isAvailable) {
      try {
        catToCache = await remoteDataSource.createCategory(category);
      } catch (_) {}
    }
    return localDataSource.insertCategory(catToCache);
  }

  Future<int> addAccount(AccountModel account) async {
    var accToCache = account;
    if (remoteDataSource.isAvailable) {
      try {
        accToCache = await remoteDataSource.createAccount(account);
      } catch (_) {}
    }
    return localDataSource.insertAccount(accToCache);
  }

  Future<void> updateAccount(AccountModel account) async {
    if (remoteDataSource.isAvailable && account.id > 0) {
      try {
        await remoteDataSource.updateAccount(account);
      } catch (_) {}
    }
    await localDataSource.updateAccount(account);
  }

  Future<void> deleteAccount(AccountModel account) async {
    if (remoteDataSource.isAvailable && account.id > 0) {
      try {
        await remoteDataSource.deleteAccount(account.id);
      } catch (_) {}
    }
    await localDataSource.deleteAccount(account);
  }

  Future<void> clearLocalCache() => localDataSource.clearUserCache();
}
