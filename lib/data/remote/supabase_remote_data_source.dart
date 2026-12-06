import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import '../../models/transaction_models.dart';

/// Kontrak lapisan data remote Supabase (Modul 12 & Modul 14).
abstract class KasKuRemoteDataSource {
  bool get isAvailable;

  Future<List<CategoryModel>> fetchCategories();
  Future<List<AccountModel>> fetchAccounts();
  Future<List<TransactionModel>> fetchTransactions();

  Future<CategoryModel> createCategory(CategoryModel category);
  Future<AccountModel> createAccount(AccountModel account);
  Future<void> updateAccount(AccountModel account);
  Future<void> deleteAccount(int id);
  Future<TransactionModel> createTransaction(TransactionModel transaction);
  Future<void> deleteTransaction(int id);
}

/// Implementasi CRUD Supabase PostgreSQL dengan Row Level Security (`user_id`).
class SupabaseKasKuRemoteDataSource implements KasKuRemoteDataSource {
  SupabaseClient? get _client =>
      Env.isSupabaseConfigured ? Supabase.instance.client : null;

  String? get _userId => _client?.auth.currentUser?.id;

  @override
  bool get isAvailable => _client != null && _userId != null;

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    final client = _client;
    if (client == null || _userId == null) return [];
    final rows = await client
        .from('categories')
        .select()
        .order('name', ascending: true);
    return rows
        .map((e) => CategoryModel.fromJson(e))
        .toList();
  }

  @override
  Future<List<AccountModel>> fetchAccounts() async {
    final client = _client;
    if (client == null || _userId == null) return [];
    final rows = await client
        .from('accounts')
        .select()
        .order('name', ascending: true);
    return rows
        .map((e) => AccountModel.fromJson(e))
        .toList();
  }

  @override
  Future<List<TransactionModel>> fetchTransactions() async {
    final client = _client;
    if (client == null || _userId == null) return [];
    final rows = await client
        .from('transactions')
        .select()
        .order('date_ms', ascending: false);
    return rows
        .map((e) => TransactionModel.fromJson(e))
        .toList();
  }

  @override
  Future<CategoryModel> createCategory(CategoryModel category) async {
    final client = _client!;
    final uid = _userId!;
    final row = await client
        .from('categories')
        .insert(category.toJson(userId: uid))
        .select()
        .single();
    return CategoryModel.fromJson(row);
  }

  @override
  Future<AccountModel> createAccount(AccountModel account) async {
    final client = _client!;
    final uid = _userId!;
    final row = await client
        .from('accounts')
        .insert(account.toJson(userId: uid))
        .select()
        .single();
    return AccountModel.fromJson(row);
  }

  @override
  Future<void> updateAccount(AccountModel account) async {
    final client = _client!;
    await client
        .from('accounts')
        .update(account.toJson())
        .eq('id', account.id);
  }

  @override
  Future<void> deleteAccount(int id) async {
    final client = _client!;
    await client.from('accounts').delete().eq('id', id);
  }

  @override
  Future<TransactionModel> createTransaction(
    TransactionModel transaction,
  ) async {
    final client = _client!;
    final uid = _userId!;
    final row = await client
        .from('transactions')
        .insert(transaction.toJson(userId: uid))
        .select()
        .single();
    return TransactionModel.fromJson(row);
  }

  @override
  Future<void> deleteTransaction(int id) async {
    final client = _client!;
    await client.from('transactions').delete().eq('id', id);
  }
}
