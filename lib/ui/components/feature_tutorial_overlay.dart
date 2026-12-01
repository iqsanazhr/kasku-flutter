import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class TutorialStep {
  final String id;
  final String title;
  final String description;
  final String category;
  final IconData icon;
  final GlobalKey? targetKey;

  const TutorialStep({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    this.targetKey,
  });
}

class FeatureTutorialOverlay extends StatelessWidget {
  final List<TutorialStep> steps;
  final int currentStepIndex;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;
  final VoidCallback onFinish;

  const FeatureTutorialOverlay({
    super.key,
    required this.steps,
    required this.currentStepIndex,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
    required this.onFinish,
  });

  Rect? _getTargetRect(GlobalKey? key) {
    if (key == null) return null;
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    final pos = box.localToGlobal(Offset.zero);
    return pos & box.size;
  }

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty || currentStepIndex >= steps.length) {
      return const SizedBox.shrink();
    }
    final step = steps[currentStepIndex];
    final targetRect = _getTargetRect(step.targetKey);
    final size = MediaQuery.of(context).size;
    final isLast = currentStepIndex == steps.length - 1;

    final showCardAbove =
        targetRect != null && targetRect.center.dy > size.height * 0.55;

    return Positioned.fill(
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            CustomPaint(
              size: size,
              painter: _SpotlightPainter(targetRect: targetRect),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: showCardAbove ? null : (targetRect != null ? (targetRect.bottom + 18).clamp(80.0, size.height - 260) : size.height * 0.35),
              bottom: showCardAbove ? (size.height - targetRect.top + 18).clamp(80.0, size.height - 260) : null,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.monzoSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.monzoBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.24),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.monzoTealLight,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(step.icon,
                                      size: 14, color: AppColors.monzoTeal),
                                  const SizedBox(width: 5),
                                  Text(
                                    step.category,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.monzoTeal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${currentStepIndex + 1} / ${steps.length}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.monzoTextSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          step.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.monzoTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          step.description,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.monzoTextSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            TextButton(
                              onPressed: onSkip,
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  color: AppColors.monzoTextSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (currentStepIndex > 0) ...[
                              OutlinedButton(
                                onPressed: onBack,
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  side: const BorderSide(
                                      color: AppColors.monzoBorder),
                                ),
                                child: const Text(
                                  'Kembali',
                                  style: TextStyle(
                                      color: AppColors.monzoTextPrimary),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            ElevatedButton(
                              onPressed: isLast ? onFinish : onNext,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.monzoTeal,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(isLast ? 'Selesai' : 'Lanjut'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? targetRect;

  _SpotlightPainter({this.targetRect});

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final path = Path()..addRect(fullRect);

    if (targetRect != null) {
      final padded = targetRect!.inflate(6);
      final rrect = RRect.fromRectAndRadius(padded, const Radius.circular(18));
      path.addRRect(rrect);
      path.fillType = PathFillType.evenOdd;
    }

    canvas.drawPath(
      path,
      Paint()..color = const Color(0xAA081420),
    );

    if (targetRect != null) {
      final padded = targetRect!.inflate(6);
      final rrect = RRect.fromRectAndRadius(padded, const Radius.circular(18));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = AppColors.monzoTealLight.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect;
  }
}
