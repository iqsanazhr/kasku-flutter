import 'package:flutter_test/flutter_test.dart';
import 'package:kasku_flutter/core/utils/currency_config.dart';
import 'package:kasku_flutter/models/transaction_models.dart';
import 'package:kasku_flutter/models/user_profile.dart';

void main() {
  group('Models & CurrencyConfig Serialization Tests', () {
    test('CurrencyConfig converts IDR to USD and back accurately', () {
      final cfg = CurrencyConfig.instance;
      cfg.setCurrentCurrency('IDR');
      expect(cfg.convertFromIdr(16250.0, 'USD'), closeTo(1.0, 0.001));
      expect(cfg.convertToIdr(1.0, 'USD'), closeTo(16250.0, 0.001));
    });

    test('TransactionModel toJson / fromJson (Supabase snake_case) round-trip', () {
      const tx = TransactionModel(
        id: 42,
        title: 'Kopi Kenangan Oat Latte',
        amount: 38000,
        type: TransactionType.expense,
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        categoryIcon: 'restaurant',
        categoryColor: 0xFFF59E0B,
        accountId: 2,
        accountName: 'GoPay',
        date: 1733440000000,
        note: 'Beli pagi',
        rawReceiptItems: [ReceiptItem(name: 'Oat Latte', quantity: 1, price: 38000)],
      );

      final json = tx.toJson(userId: 'uid-1', includeId: true);
      expect(json['user_id'], 'uid-1');
      expect(json['category_id'], 1);
      expect(json['account_id'], 2);

      final decoded = TransactionModel.fromJson(json);
      expect(decoded.id, 42);
      expect(decoded.title, 'Kopi Kenangan Oat Latte');
      expect(decoded.amount, 38000);
      expect(decoded.rawReceiptItems.length, 1);
    });

    test('AccountModel & CategoryModel toMap/fromMap + toJson/fromJson', () {
      const acc = AccountModel(
        id: 5,
        name: 'Bank BCA',
        type: 'BANK',
        balance: 8450000,
        iconName: 'account_balance',
      );
      final fromJson = AccountModel.fromJson(acc.toJson(includeId: true));
      expect(fromJson.name, 'Bank BCA');
      expect(fromJson.balance, 8450000);

      const cat = CategoryModel(
        id: 3,
        name: 'Transportasi',
        iconName: 'directions_car',
        colorHex: 0xFF10B981,
        type: TransactionType.expense,
      );
      final fromMap = CategoryModel.fromMap(cat.toMap(includeId: true));
      expect(fromMap.name, 'Transportasi');
      expect(fromMap.type, TransactionType.expense);
    });

    test('UserProfile fromJson/toJson round-trip', () {
      const user = UserProfile(
        id: 'u-123',
        email: 'iqsan@mhs.unsoed.ac.id',
        fullName: 'Iqsan Azhar',
      );
      final parsed = UserProfile.fromJson(user.toJson());
      expect(parsed.id, 'u-123');
      expect(parsed.email, 'iqsan@mhs.unsoed.ac.id');
      expect(parsed.fullName, 'Iqsan Azhar');
    });
  });
}
