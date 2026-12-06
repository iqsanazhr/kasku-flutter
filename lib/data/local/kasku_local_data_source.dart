import 'package:sqflite/sqflite.dart';
import '../../models/transaction_models.dart';
import 'kasku_database.dart';

/// Kontrak lapisan akses data lokal (cache offline SQLite) — memudahkan
/// pengujian dengan Fake Data Source (Modul 14 & Modul 15).
abstract class KasKuLocalDataSource {
  Future<void> ensureDefaultData();
  Future<List<TransactionModel>> getTransactions();
  Future<List<CategoryModel>> getCategories();
  Future<List<AccountModel>> getAccounts();
  Future<int> insertTransactionAndUpdateBalance(TransactionModel transaction);
  Future<void> deleteTransactionAndRevertBalance(TransactionModel transaction);
  Future<int> insertCategory(CategoryModel category);
  Future<int> insertAccount(AccountModel account);
  Future<void> updateAccount(AccountModel account);
  Future<void> deleteAccount(AccountModel account);
  Future<void> replaceCache({
    required List<CategoryModel> categories,
    required List<AccountModel> accounts,
    required List<TransactionModel> transactions,
  });
  Future<void> clearUserCache();
}

class SqliteKasKuLocalDataSource implements KasKuLocalDataSource {
  final KasKuDatabase _dbHelper;

  SqliteKasKuLocalDataSource(this._dbHelper);

  @override
  Future<void> ensureDefaultData() => _dbHelper.ensureDefaultData();

  @override
  Future<List<TransactionModel>> getTransactions() async {
    final db = await _dbHelper.database;
    final rows = await db.query('transactions', orderBy: 'date DESC');
    return rows.map(TransactionModel.fromMap).toList();
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final db = await _dbHelper.database;
    final rows = await db.query('categories', orderBy: 'name ASC');
    return rows.map(CategoryModel.fromMap).toList();
  }

  @override
  Future<List<AccountModel>> getAccounts() async {
    final db = await _dbHelper.database;
    final rows = await db.query('accounts', orderBy: 'name ASC');
    return rows.map(AccountModel.fromMap).toList();
  }

  @override
  Future<int> insertTransactionAndUpdateBalance(
    TransactionModel transaction,
  ) async {
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      final insertedId = await txn.insert(
        'transactions',
        transaction.toMap(includeId: transaction.id > 0),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      final delta = switch (transaction.type) {
        TransactionType.income => transaction.amount,
        TransactionType.expense => -transaction.amount,
        TransactionType.transfer => -transaction.amount,
      };
      await txn.rawUpdate(
        'UPDATE accounts SET balance = balance + ? WHERE id = ?',
        [delta, transaction.accountId],
      );
      return insertedId;
    });
  }

  @override
  Future<void> deleteTransactionAndRevertBalance(
    TransactionModel transaction,
  ) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
      final delta = switch (transaction.type) {
        TransactionType.income => -transaction.amount,
        TransactionType.expense => transaction.amount,
        TransactionType.transfer => transaction.amount,
      };
      await txn.rawUpdate(
        'UPDATE accounts SET balance = balance + ? WHERE id = ?',
        [delta, transaction.accountId],
      );
    });
  }

  @override
  Future<int> insertCategory(CategoryModel category) async {
    final db = await _dbHelper.database;
    return db.insert(
      'categories',
      category.toMap(includeId: category.id > 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<int> insertAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    return db.insert(
      'accounts',
      account.toMap(includeId: account.id > 0),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> updateAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  @override
  Future<void> deleteAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    await db.delete(
      'accounts',
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  @override
  Future<void> replaceCache({
    required List<CategoryModel> categories,
    required List<AccountModel> accounts,
    required List<TransactionModel> transactions,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('accounts');
      if (categories.isNotEmpty) {
        await txn.delete('categories');
        for (final cat in categories) {
          await txn.insert(
            'categories',
            cat.toMap(includeId: cat.id > 0),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      for (final acc in accounts) {
        await txn.insert(
          'accounts',
          acc.toMap(includeId: acc.id > 0),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final tx in transactions) {
        await txn.insert(
          'transactions',
          tx.toMap(includeId: tx.id > 0),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  @override
  Future<void> clearUserCache() => _dbHelper.clearUserTables();
}
