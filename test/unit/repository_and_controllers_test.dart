import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kasku_flutter/controllers/auth_controller.dart';
import 'package:kasku_flutter/controllers/kasku_controller.dart';
import 'package:kasku_flutter/data/repository/kasku_repository.dart';
import 'package:kasku_flutter/models/transaction_models.dart';
import '../mock/fake_kasku_data_sources.dart';

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('KasKuRepository (Fake Remote + Local Cache) Tests', () {
    test('loadAll menyinkronkan data Supabase ke cache lokal saat online', () async {
      final local = FakeKasKuLocalDataSource();
      final remote = FakeKasKuRemoteDataSource(online: true)
        ..remoteAccounts.add(const AccountModel(
          id: 99,
          name: 'GoPay Cloud',
          type: 'E_WALLET',
          balance: 500000,
          iconName: 'account_balance_wallet',
        ));

      final repo = KasKuRepository(
        localDataSource: local,
        remoteDataSource: remote,
      );

      final snapshot = await repo.loadAll(syncRemote: true);
      expect(snapshot.fromOfflineCache, isFalse);
      expect(snapshot.accounts.length, 1);
      expect(snapshot.accounts.first.name, 'GoPay Cloud');
    });

    test('loadAll otomatis fallback ke cache lokal saat remote gagal (offline)', () async {
      final local = FakeKasKuLocalDataSource();
      final remote = FakeKasKuRemoteDataSource(
        online: true,
        shouldThrowOnFetch: true,
      );

      final repo = KasKuRepository(
        localDataSource: local,
        remoteDataSource: remote,
      );

      final snapshot = await repo.loadAll(syncRemote: true);
      expect(snapshot.fromOfflineCache, isTrue);
      expect(snapshot.accounts.first.name, 'Bank BCA');
    });

    test('addTransaction & deleteTransaction memperbarui saldo dompet secara atomik', () async {
      final local = FakeKasKuLocalDataSource();
      final remote = FakeKasKuRemoteDataSource(online: true);
      final repo = KasKuRepository(
        localDataSource: local,
        remoteDataSource: remote,
      );

      final controller = KasKuController(repo);
      await controller.init(syncRemote: false);
      expect(controller.totalBalance, 1000000);

      const tx = TransactionModel(
        title: 'Makan Siang',
        amount: 45000,
        type: TransactionType.expense,
        categoryId: 1,
        categoryName: 'Makanan & Minuman',
        categoryIcon: 'restaurant',
        categoryColor: 0xFFF59E0B,
        accountId: 1,
        accountName: 'Bank BCA',
        date: 1733440000000,
      );

      final newId = await controller.addTransaction(tx);
      expect(controller.transactions.length, 1);
      expect(controller.totalBalance, 955000);
      expect(remote.remoteTransactions.length, 1);

      await controller.deleteTransaction(tx.copyWith(id: newId));
      expect(controller.transactions, isEmpty);
      expect(controller.totalBalance, 1000000);
    });
  });

  group('AuthController GetX Unit Tests', () {
    test('login sukses mengubah isLoggedIn menjadi true dan logout mereset sesi', () async {
      bool cacheCleared = false;
      final fakeAuth = FakeAuthService(remoteEnabled: true);
      final ctrl = AuthController(
        authService: fakeAuth,
        onLoggedOut: () async => cacheCleared = true,
      );
      ctrl.onInit();

      expect(ctrl.isLoggedIn, isFalse);

      final failed = await ctrl.login(email: 'andi@unsoed.ac.id', password: 'salah');
      expect(failed, isFalse);
      expect(ctrl.error, isNotNull);
      expect(ctrl.isLoggedIn, isFalse);

      final ok = await ctrl.login(email: 'andi@unsoed.ac.id', password: '123456');
      expect(ok, isTrue);
      expect(ctrl.isLoggedIn, isTrue);
      expect(ctrl.user?.email, 'andi@unsoed.ac.id');

      await ctrl.logout();
      expect(ctrl.isLoggedIn, isFalse);
      expect(cacheCleared, isTrue);

      ctrl.onClose();
      fakeAuth.dispose();
    });

    test('register membuat akun baru dan mengaktifkan sesi login', () async {
      final fakeAuth = FakeAuthService(remoteEnabled: true);
      final ctrl = AuthController(authService: fakeAuth);
      ctrl.onInit();

      final ok = await ctrl.register(
        fullName: 'Budi Santoso',
        email: 'budi@unsoed.ac.id',
        password: 'password123',
      );
      expect(ok, isTrue);
      expect(ctrl.isLoggedIn, isTrue);
      expect(ctrl.user?.fullName, 'Budi Santoso');

      ctrl.onClose();
      fakeAuth.dispose();
    });
  });
}
