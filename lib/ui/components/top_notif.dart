import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum TopNotifType { success, error, info, warning }

class TopNotifData {
  final String title;
  final String? message;
  final TopNotifType type;
  final IconData? icon;
  final int durationMs;
  final int id;

  TopNotifData({
    required this.title,
    this.message,
    this.type = TopNotifType.success,
    this.icon,
    this.durationMs = 3500,
    int? id,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch;
}

class TopNotif extends ChangeNotifier {
  static final TopNotif instance = TopNotif._internal();
  TopNotif._internal();

  TopNotifData? _current;
  TopNotifData? get current => _current;

  Timer? _timer;

  void show({
    required String title,
    String? message,
    TopNotifType type = TopNotifType.success,
    IconData? icon,
    int durationMs = 3500,
  }) {
    _timer?.cancel();
    final data = TopNotifData(
      title: title,
      message: message,
      type: type,
      icon: icon,
      durationMs: durationMs,
    );
    _current = data;
    notifyListeners();

    _timer = Timer(Duration(milliseconds: durationMs), () {
      if (_current?.id == data.id) {
        _current = null;
        notifyListeners();
      }
    });
  }

  void dismiss() {
    _timer?.cancel();
    _current = null;
    notifyListeners();
  }

  static void showSuccess(String title, [String? message, int durationMs = 3500]) {
    instance.show(title: title, message: message, type: TopNotifType.success, durationMs: durationMs);
  }

  static void showError(String title, [String? message, int durationMs = 4200]) {
    instance.show(title: title, message: message, type: TopNotifType.error, durationMs: durationMs);
  }

  static void showInfo(String title, [String? message, int durationMs = 3500]) {
    instance.show(title: title, message: message, type: TopNotifType.info, durationMs: durationMs);
  }

  static void showWarning(String title, [String? message, int durationMs = 3800]) {
    instance.show(title: title, message: message, type: TopNotifType.warning, durationMs: durationMs);
  }
}

class TopNotifHost extends StatelessWidget {
  const TopNotifHost({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: TopNotif.instance,
      builder: (context, _) {
        final data = TopNotif.instance.current;
        return Positioned(
          top: 0,
          left: 16,
          right: 16,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: AnimatedSwitcher(
                // Asymmetric enter (220ms) / faster exit (160ms) per /emil-design-eng
                duration: const Duration(milliseconds: 220),
                reverseDuration: const Duration(milliseconds: 160),
                switchInCurve: EmilCurves.easeOut,
                switchOutCurve: EmilCurves.easeOut,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.35),
                        end: Offset.zero,
                      ).animate(animation),
                      child: ScaleTransition(
                        // Never animate from scale(0) — start from 0.95
                        scale: Tween<double>(begin: 0.95, end: 1.0).animate(animation),
                        child: child,
                      ),
                    ),
                  );
                },
                child: data == null
                    ? const SizedBox.shrink()
                    : _TopNotifBanner(
                        key: ValueKey(data.id),
                        data: data,
                        onDismiss: TopNotif.instance.dismiss,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopNotifBanner extends StatelessWidget {
  final TopNotifData data;
  final VoidCallback onDismiss;

  const _TopNotifBanner({
    super.key,
    required this.data,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final (Color badgeColor, IconData defaultIcon) = switch (data.type) {
      TopNotifType.success => (AppColors.monzoIncomeGreen, Icons.check_rounded),
      TopNotifType.error => (AppColors.monzoExpenseRed, Icons.error_outline_rounded),
      TopNotifType.warning => (AppColors.copilotAmber, Icons.warning_amber_rounded),
      TopNotifType.info => (AppColors.copilotBlue, Icons.auto_awesome_rounded),
    };

    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GestureDetector(
            onTap: onDismiss,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: ShapeDecoration(
                color: Colors.white,
                shape: AppColors.squircle(
                  22,
                  side: BorderSide(color: badgeColor.withOpacity(0.22), width: 0.8),
                ),
                shadows: AppColors.copilotCardShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(data.icon ?? defaultIcon, color: Colors.white, size: 17),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.monzoTextPrimary,
                            decoration: TextDecoration.none,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (data.message != null && data.message!.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            data.message!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.monzoTextSecondary,
                              decoration: TextDecoration.none,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.close_rounded, size: 17, color: AppColors.monzoTextTertiary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
