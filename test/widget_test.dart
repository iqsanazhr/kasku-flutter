import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasku_flutter/core/utils/currency_config.dart';
import 'package:kasku_flutter/ui/screens/splash_screen.dart';

void main() {
  test('CurrencyConfig converts IDR to USD and back', () {
    final cfg = CurrencyConfig.instance;
    cfg.setCurrentCurrency('IDR');
    expect(cfg.convertFromIdr(16250.0, 'USD'), closeTo(1.0, 0.001));
    expect(cfg.convertToIdr(1.0, 'USD'), closeTo(16250.0, 0.001));
  });

  testWidgets('KasKuSplashScreen renders KasKu branding', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: KasKuSplashScreen(onSplashFinished: () {}),
      ),
    );
    expect(find.text('KasKu'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2100));
  });
}
