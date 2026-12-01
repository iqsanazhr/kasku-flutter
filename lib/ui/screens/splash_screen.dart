import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class KasKuSplashScreen extends StatefulWidget {
  final VoidCallback onSplashFinished;

  const KasKuSplashScreen({
    super.key,
    required this.onSplashFinished,
  });

  @override
  State<KasKuSplashScreen> createState() => _KasKuSplashScreenState();
}

class _KasKuSplashScreenState extends State<KasKuSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _masterController;
  late final AnimationController _pulseController;
  late final Animation<double> _masterAnimation;
  late final Animation<double> _pulseAnimation;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _masterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _masterAnimation = CurvedAnimation(
      parent: _masterController,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.025).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startSequence();
  }

  Future<void> _startSequence() async {
    await _masterController.forward();
    if (!mounted) return;
    _holdTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) {
        widget.onSplashFinished();
      }
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _masterController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  double _smoothRange(double progress, double start, double end) {
    if (progress <= start) return 0.0;
    if (progress >= end) return 1.0;
    final t = (progress - start) / (end - start);
    return t * t * (3.0 - 2.0 * t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ceramicBackground,
      body: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_masterAnimation, _pulseAnimation]),
          builder: (context, _) {
            final p = _masterAnimation.value;
            final cardScale = 0.5 + 0.5 * _smoothRange(p, 0.0, 0.40);
            final bar1Progress = _smoothRange(p, 0.14, 0.48);
            final bar2Progress = _smoothRange(p, 0.30, 0.64);
            final bar3Progress = _smoothRange(p, 0.46, 0.80);
            final sparkProgress = _smoothRange(p, 0.65, 0.95);
            final textAlpha = _smoothRange(p, 0.60, 0.95);
            final textSlideY = (1.0 - textAlpha) * 14.0;

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: cardScale * _pulseAnimation.value,
                    child: SizedBox(
                      width: 118,
                      height: 118,
                      child: CustomPaint(
                        painter: _RoyalCobaltAscendPainter(
                          bar1Progress: bar1Progress,
                          bar2Progress: bar2Progress,
                          bar3Progress: bar3Progress,
                          sparkProgress: sparkProgress,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Transform.translate(
                    offset: Offset(0, textSlideY),
                    child: Opacity(
                      opacity: textAlpha,
                      child: const Column(
                        children: [
                          Text(
                            'KasKu',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.monzoNavy,
                              fontSize: 28,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Smart Cash Flow & AI Expense Tracker',
                            style: TextStyle(
                              color: AppColors.monzoTextSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Opacity(
                    opacity: textAlpha,
                    child: _WaveDots(phase: _pulseController.value),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WaveDots extends StatelessWidget {
  final double phase;
  const _WaveDots({required this.phase});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final offset = math.sin((phase * math.pi * 2) + (i * 0.9)) * 3.5;
        return Transform.translate(
          offset: Offset(0, offset),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.monzoTeal,
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}

class _RoyalCobaltAscendPainter extends CustomPainter {
  final double bar1Progress;
  final double bar2Progress;
  final double bar3Progress;
  final double sparkProgress;

  _RoyalCobaltAscendPainter({
    required this.bar1Progress,
    required this.bar2Progress,
    required this.bar3Progress,
    required this.sparkProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.226));

    canvas.drawShadow(
      Path()..addRRect(rrect),
      const Color(0xFF0D47A1).withOpacity(0.38),
      18,
      true,
    );

    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0D47A1), Color(0xFF1A73E8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    final barW = w * 0.14;
    final baseBottom = h * 0.78;
    final radius = Radius.circular(barW / 2);

    void drawBar(double leftFrac, double fullHeightFrac, double progress, Color color) {
      if (progress <= 0) return;
      final fullH = h * fullHeightFrac;
      final currH = math.max(barW, fullH * progress);
      final left = w * leftFrac;
      final top = baseBottom - currH;
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, barW, currH),
        radius,
      );
      canvas.drawRRect(barRect, Paint()..color = color);
    }

    drawBar(0.218, 0.25, bar1Progress, const Color(0xFF93C5FD).withOpacity(0.75));
    drawBar(0.430, 0.383, bar2Progress, const Color(0xFFDBEAFE));
    drawBar(0.641, 0.531, bar3Progress, Colors.white);

    if (sparkProgress > 0) {
      final cx = w * 0.328;
      final cy = h * 0.297;
      final r = (w * 0.086) * sparkProgress;
      final path = Path()
        ..moveTo(cx, cy - r)
        ..quadraticBezierTo(cx, cy, cx + r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy + r)
        ..quadraticBezierTo(cx, cy, cx - r, cy)
        ..quadraticBezierTo(cx, cy, cx, cy - r)
        ..close();

      canvas.drawPath(
        path,
        Paint()..color = const Color(0xFFBFDBFE).withOpacity(sparkProgress),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoyalCobaltAscendPainter oldDelegate) {
    return oldDelegate.bar1Progress != bar1Progress ||
        oldDelegate.bar2Progress != bar2Progress ||
        oldDelegate.bar3Progress != bar3Progress ||
        oldDelegate.sparkProgress != sparkProgress;
  }
}
