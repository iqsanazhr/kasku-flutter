import 'dart:async';
import 'package:flutter/material.dart';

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
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.5),
                        end: Offset.zero,
                      ).animate(animation),
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.88, end: 1.0).animate(animation),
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
      TopNotifType.success => (const Color(0xFF22C55E), Icons.check_rounded),
      TopNotifType.error => (const Color(0xFFEF4444), Icons.error_outline_rounded),
      TopNotifType.warning => (const Color(0xFFF59E0B), Icons.warning_amber_rounded),
      TopNotifType.info => (const Color(0xFF0EA5E9), Icons.auto_awesome_rounded),
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: Colors.white,
          elevation: 8,
          shadowColor: Colors.black.withOpacity(0.18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: badgeColor.withOpacity(0.28), width: 1),
          ),
          child: InkWell(
            onTap: onDismiss,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF142232),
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
                              color: Color(0xFF6E8092),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onDismiss,
                    child: const Icon(Icons.close_rounded, size: 17, color: Color(0xFFA4B0BD)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
