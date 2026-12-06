import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class KasKuDatabase {
  static final KasKuDatabase instance = KasKuDatabase._internal();
  KasKuDatabase._internal();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'kasku_database.db');
    return openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedDefaultCategories(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_transactions_date
            ON transactions (date DESC)
          ''');
          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_transactions_account
            ON transactions (accountId)
          ''');
          await db.execute('''
            CREATE INDEX IF NOT EXISTS idx_transactions_category
            ON transactions (categoryId)
          ''');
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        iconName TEXT NOT NULL,
        colorHex INTEGER NOT NULL,
        type TEXT NOT NULL DEFAULT 'EXPENSE'
      )
    ''');

    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0.0,
        iconName TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        categoryId INTEGER NOT NULL,
        categoryName TEXT NOT NULL,
        categoryIcon TEXT NOT NULL,
        categoryColor INTEGER NOT NULL,
        accountId INTEGER NOT NULL,
        accountName TEXT NOT NULL,
        date INTEGER NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        receiptImagePath TEXT,
        rawReceiptItemsJson TEXT,
        FOREIGN KEY (categoryId) REFERENCES categories (id) ON DELETE RESTRICT,
        FOREIGN KEY (accountId) REFERENCES accounts (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        categoryId INTEGER NOT NULL,
        categoryName TEXT NOT NULL,
        monthlyLimit REAL NOT NULL,
        monthYear TEXT NOT NULL,
        FOREIGN KEY (categoryId) REFERENCES categories (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE ai_summaries (
        monthYear TEXT PRIMARY KEY,
        overallHealthScore INTEGER NOT NULL,
        executiveSummary TEXT NOT NULL,
        burnRateWarning TEXT NOT NULL,
        daysUntilBudgetRunsOut INTEGER,
        topSpendingCategoriesJson TEXT NOT NULL,
        actionableTipsJson TEXT NOT NULL,
        generatedAt INTEGER NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions (date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_account ON transactions (accountId)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category ON transactions (categoryId)',
    );
  }

  Future<void> _seedDefaultCategories(DatabaseExecutor db) async {
    final defaults = [
      {'name': 'Makanan & Minuman', 'iconName': 'restaurant', 'colorHex': 0xFFF59E0B, 'type': 'EXPENSE'},
      {'name': 'Belanja & Supermarket', 'iconName': 'shopping_cart', 'colorHex': 0xFF3B82F6, 'type': 'EXPENSE'},
      {'name': 'Transportasi', 'iconName': 'directions_car', 'colorHex': 0xFF10B981, 'type': 'EXPENSE'},
      {'name': 'Tagihan & Utilitas', 'iconName': 'receipt_long', 'colorHex': 0xFFEF4444, 'type': 'EXPENSE'},
      {'name': 'Hiburan & Rekreasi', 'iconName': 'movie', 'colorHex': 0xFF8B5CF6, 'type': 'EXPENSE'},
      {'name': 'Kesehatan', 'iconName': 'medical_services', 'colorHex': 0xFFEC4899, 'type': 'EXPENSE'},
      {'name': 'Pendidikan & Buku', 'iconName': 'school', 'colorHex': 0xFF6366F1, 'type': 'EXPENSE'},
      {'name': 'Gaji & Pendapatan', 'iconName': 'payments', 'colorHex': 0xFF059669, 'type': 'INCOME'},
      {'name': 'Investasi & Dividen', 'iconName': 'trending_up', 'colorHex': 0xFF0284C7, 'type': 'INCOME'},
      {'name': 'Freelance & Usaha', 'iconName': 'work', 'colorHex': 0xFF7C3AED, 'type': 'INCOME'},
    ];
    final batch = db.batch();
    for (final cat in defaults) {
      batch.insert('categories', cat);
    }
    await batch.commit(noResult: true);
  }

  Future<void> ensureDefaultData() async {
    final db = await database;
    final countResult = await db.rawQuery('SELECT COUNT(*) as cnt FROM categories');
    final count = Sqflite.firstIntValue(countResult) ?? 0;
    if (count == 0) {
      await _seedDefaultCategories(db);
    }
  }

  /// Membersihkan data transaksi & dompet pengguna saat logout agar akun
  /// berikutnya tidak melihat cache akun sebelumnya.
  Future<void> clearUserTables() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('accounts');
      await txn.delete('ai_summaries');
    });
  }
}
