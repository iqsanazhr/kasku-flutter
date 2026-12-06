import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasku_flutter/views/splash_screen.dart';
import 'package:lottie/lottie.dart';

void main() {
  testWidgets('KasKuSplashScreen renders KasKu branding',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: KasKuSplashScreen(onSplashFinished: () {}),
      ),
    );
    expect(find.text('KasKu'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2100));
  });

  testWidgets(
      'EffectCraft kasku_splash.json renders visible Cobalt pixels in Flutter',
      (tester) async {
    final bytes = File('assets/animations/kasku_splash.json').readAsBytesSync();
    final comp = await LottieComposition.fromBytes(bytes);
    expect(comp.layers.length, 8);

    final cobaltPixels = await tester.runAsync(() async {
      final drawable = LottieDrawable(comp);
      drawable.setProgress(0.85);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, 256, 256));
      canvas.drawColor(const Color(0xFFF9FAFC), BlendMode.src);
      drawable.draw(canvas, const Rect.fromLTWH(0, 0, 256, 256));
      final picture = recorder.endRecording();
      final image = await picture.toImage(256, 256);

      final raw = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List();
      int count = 0;
      for (int i = 0; i < raw.length; i += 4) {
        if (raw[i + 2] > raw[i] + 30) count++;
      }
      image.dispose();
      picture.dispose();
      return count;
    });

    expect(cobaltPixels, greaterThan(5000));
  });
}
