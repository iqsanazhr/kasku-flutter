import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../../core/theme/app_colors.dart';

/// Copilot Money x EffectCraft "Cobalt Momentum" Splash Screen
/// Plays the 60 FPS EffectCraft vector Lottie (`assets/animations/kasku_splash.json`)
/// paired with Fable 5.2 staggered kinetic typography over `#F9FAFC`.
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _holdTimer;
  Timer? _safetyTimer;
  bool _hasStarted = false;
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // Fallback trigger in case Lottie composition loads asynchronously in tests
    _safetyTimer = Timer(const Duration(milliseconds: 2200), _finishOnce);
  }

  void _startPlayback(Duration duration) {
    if (_hasStarted || !mounted) return;
    _hasStarted = true;
    _controller.duration = duration;
    _controller.forward().whenComplete(() {
      if (!mounted) return;
      _holdTimer = Timer(const Duration(milliseconds: 280), _finishOnce);
    });
  }

  void _finishOnce() {
    if (_hasFinished || !mounted) return;
    _hasFinished = true;
    _holdTimer?.cancel();
    _safetyTimer?.cancel();
    widget.onSplashFinished();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _safetyTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  double _curvedInterval(double value, double begin, double end) {
    if (value <= begin) return 0.0;
    if (value >= end) return 1.0;
    final t = (value - begin) / (end - begin);
    return EmilCurves.easeOut.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.monzoBackground,
        body: Stack(
          children: [
            // Subtle top Copilot Atmospheric Mist
            Positioned(
              top: -120,
              left: -60,
              right: -60,
              height: 360,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.topCenter,
                      radius: 0.9,
                      colors: [
                        AppColors.copilotBlue.withOpacity(0.11),
                        AppColors.copilotBlueSky.withOpacity(0.04),
                        AppColors.monzoBackground.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final p = _controller.value;
                  final titleT = _curvedInterval(p, 0.36, 0.74);
                  final subT = _curvedInterval(p, 0.48, 0.86);

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // EffectCraft "Cobalt Momentum" 60 FPS Vector Lottie
                        SizedBox(
                          width: 224,
                          height: 224,
                          child: Lottie.asset(
                            'assets/animations/kasku_splash.json',
                            controller: _controller,
                            fit: BoxFit.contain,
                            frameRate: FrameRate.max,
                            onLoaded: (composition) {
                              _startPlayback(composition.duration);
                            },
                            errorBuilder: (_, __, ___) {
                              if (!_hasStarted) {
                                _startPlayback(
                                    const Duration(milliseconds: 1400));
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Staggered Fable 5.2 Wordmark Entrance
                        Transform.translate(
                          offset: Offset(0, (1.0 - titleT) * 14.0),
                          child: Opacity(
                            opacity: titleT,
                            child: const Text(
                              'KasKu',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.monzoTextPrimary,
                                fontSize: 30,
                                letterSpacing: -0.7,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Transform.translate(
                          offset: Offset(0, (1.0 - subT) * 10.0),
                          child: Opacity(
                            opacity: subT,
                            child: const Text(
                              'Smart Cash Flow & AI Finance',
                              style: TextStyle(
                                color: AppColors.monzoTextTertiary,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
