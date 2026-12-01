import 'package:flutter/foundation.dart';
import '../../domain/models/transaction_models.dart';
import '../local/kasku_database.dart';

class KasKuRepository extends ChangeNotifier {
  final KasKuDatabase _dbHelper;

  KasKuRepository(this._dbHelper);

  List<TransactionModel> _transactions = [];
  List<TransactionModel> get transactions => List.unmodifiable(_transactions);

  List<CategoryModel> _categories = [];
  List<CategoryModel> get categories => List.unmodifiable(_categories);

  List<AccountModel> _accounts = [];
  List<AccountModel> get accounts => List.unmodifiable(_accounts);

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> init() async {
    await _dbHelper.ensureDefaultData();
    await refreshAll();
    _initialized = true;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    final db = await _dbHelper.database;
    final txRows = await db.query('transactions', orderBy: 'date DESC');
    final catRows = await db.query('categories', orderBy: 'name ASC');
    final accRows = await db.query('accounts', orderBy: 'name ASC');

    _transactions = txRows.map(TransactionModel.fromMap).toList();
    _categories = catRows.map(CategoryModel.fromMap).toList();
    _accounts = accRows.map(AccountModel.fromMap).toList();
    notifyListeners();
  }

  Future<int> addTransaction(TransactionModel transaction) async {
    final db = await _dbHelper.database;
    final id = await db.transaction((txn) async {
      final insertedId = await txn.insert('transactions', transaction.toMap());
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
    await refreshAll();
    return id;
  }

  Future<void> deleteTransaction(TransactionModel transaction) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('transactions', where: 'id = ?', whereArgs: [transaction.id]);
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
    await refreshAll();
  }

  Future<int> addCategory(CategoryModel category) async {
    final db = await _dbHelper.database;
    final id = await db.insert('categories', category.toMap());
    await refreshAll();
    return id;
  }

  Future<int> addAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    final id = await db.insert('accounts', account.toMap());
    await refreshAll();
    return id;
  }

  Future<void> updateAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
    await refreshAll();
  }

  Future<void> deleteAccount(AccountModel account) async {
    final db = await _dbHelper.database;
    await db.delete('accounts', where: 'id = ?', whereArgs: [account.id]);
    await refreshAll();
  }
}
