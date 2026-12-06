import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:kasku_flutter/controllers/auth_controller.dart';
import 'package:kasku_flutter/views/login_view.dart';
import 'package:kasku_flutter/views/register_view.dart';
import '../mock/fake_kasku_data_sources.dart';

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('LoginView menampilkan error validasi saat email & password kosong/salah',
      (WidgetTester tester) async {
    final fakeAuth = FakeAuthService(remoteEnabled: true);
    Get.put<AuthController>(AuthController(authService: fakeAuth));

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginView()),
    );

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'bukan-email',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Kata sandi minimal 6 karakter'), findsOneWidget);

    fakeAuth.dispose();
  });

  testWidgets('LoginView berhasil login dengan kredensial valid',
      (WidgetTester tester) async {
    final fakeAuth = FakeAuthService(remoteEnabled: true);
    final authCtrl = Get.put<AuthController>(
      AuthController(authService: fakeAuth),
    );

    await tester.pumpWidget(
      const GetMaterialApp(home: LoginView()),
    );

    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'andi@mhs.unsoed.ac.id',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(authCtrl.isLoggedIn, isTrue);
    expect(authCtrl.user?.email, 'andi@mhs.unsoed.ac.id');

    fakeAuth.dispose();
  });

  testWidgets('RegisterView memvalidasi konfirmasi password tidak cocok',
      (WidgetTester tester) async {
    final fakeAuth = FakeAuthService(remoteEnabled: true);
    Get.put<AuthController>(AuthController(authService: fakeAuth));

    await tester.pumpWidget(
      const GetMaterialApp(home: RegisterView()),
    );

    await tester.enterText(
      find.byKey(const Key('register_name_field')),
      'Iqsan Azhar',
    );
    await tester.enterText(
      find.byKey(const Key('register_email_field')),
      'iqsan@mhs.unsoed.ac.id',
    );
    await tester.enterText(
      find.byKey(const Key('register_password_field')),
      '123456',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm_field')),
      '654321',
    );

    await tester.ensureVisible(find.byKey(const Key('register_submit_button')));
    await tester.tap(find.byKey(const Key('register_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi kata sandi tidak cocok'), findsOneWidget);

    fakeAuth.dispose();
  });
}
