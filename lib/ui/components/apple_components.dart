import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Emil Design Engineering tactile press feedback:
/// Subtle scale(0.97) on press with 140ms custom ease-out curve.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value && widget.onTap != null) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) {
        _setPressed(false);
        widget.onTap?.call();
      },
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: EmilCurves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Copilot Money inspired Squircle Card with multi-layer blue-tinted glass shadow.
class AppleCard extends StatelessWidget {
  final Widget child;
  final double cornerRadius;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const AppleCard({
    super.key,
    required this.child,
    this.cornerRadius = 24,
    this.backgroundColor = AppColors.monzoSurface,
    this.borderColor = AppColors.monzoBorder,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    final cardBody = Container(
      decoration: ShapeDecoration(
        color: backgroundColor,
        shape: AppColors.squircle(
          cornerRadius,
          side: BorderSide(color: borderColor, width: 0.7),
        ),
        shadows: AppColors.copilotCardShadow,
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return cardBody;
    return PressableScale(onTap: onTap, child: cardBody);
  }
}

/// Shared Copilot Money Atmospheric Blue Fade backdrop for consistent headers across all tabs.
class CopilotAtmosphericBackdrop extends StatelessWidget {
  final double height;
  const CopilotAtmosphericBackdrop({super.key, this.height = 240});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.copilotAtmosphericHeader,
        ),
      ),
    );
  }
}

/// Copilot Money Soft Pill Button (used in cards, sheets, and modals)
class CopilotSoftButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isSolid;
  final Color? customColor;

  const CopilotSoftButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.isPrimary = true,
    this.isSolid = false,
    this.customColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = customColor ?? AppColors.copilotBlue;
    final bgColor = isSolid
        ? accent
        : (isPrimary ? accent.withOpacity(0.11) : AppColors.monzoElevated);
    final fgColor = isSolid
        ? Colors.white
        : (isPrimary ? accent : AppColors.monzoTextSecondary);

    return PressableScale(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1.0,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(100),
            border: (!isSolid && isPrimary)
                ? Border.all(color: accent.withOpacity(0.24), width: 0.8)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: fgColor, size: 17),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Copilot Money Section Header (e.g. "AKTIVITAS TERBARU" + "Lihat semua >")
class CopilotSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const CopilotSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.monzoTextTertiary,
            ),
          ),
          if (actionLabel != null && onActionTap != null)
            PressableScale(
              onTap: onActionTap,
              child: Row(
                children: [
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.monzoTextTertiary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: AppColors.monzoTextTertiary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AppleAiBadge extends StatelessWidget {
  final String text;
  final IconData? icon;

  const AppleAiBadge({
    super.key,
    required this.text,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.copilotBlueSoft,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.copilotBlueBorder, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.copilotBlue, size: 14),
            const SizedBox(width: 6),
          ] else ...[
            const Text('✦', style: TextStyle(fontSize: 12, color: AppColors.copilotBlue)),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.copilotBlue,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class AppleSegmentedControl<T> extends StatelessWidget {
  final List<T> items;
  final T selectedItem;
  final ValueChanged<T> onItemSelected;
  final String Function(T) labelProvider;

  const AppleSegmentedControl({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onItemSelected,
    required this.labelProvider,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.monzoElevated,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item == selectedItem;
          return Expanded(
            child: PressableScale(
              pressedScale: 0.98,
              onTap: () => onItemSelected(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: EmilCurves.iosDrawer,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.monzoSurface : Colors.transparent,
                  borderRadius: BorderRadius.circular(12), // Concentric: 16 - 4 = 12
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: Color(0x12143352),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labelProvider(item),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.monzoTextPrimary
                        : AppColors.monzoTextSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Parses numeric inputs flexibly: supports plain integers (`500000`),
/// Indonesian thousands dots (`500.000`), commas (`500,000`), and decimal currencies (`12.50`).
double parseAmountInput(String raw, {String currencyCode = 'IDR'}) {
  final trimmed = raw.replaceAll(RegExp(r'\s+'), '');
  if (trimmed.isEmpty) return 0.0;

  if (currencyCode == 'IDR' || currencyCode == 'JPY') {
    final digitsOnly = trimmed.replaceAll('.', '').replaceAll(',', '');
    return double.tryParse(digitsOnly) ?? 0.0;
  }

  // For decimal currencies: handle both "1,250.50" and "12,50"
  if (trimmed.contains('.') && trimmed.contains(',')) {
    return double.tryParse(trimmed.replaceAll(',', '')) ?? 0.0;
  }
  return double.tryParse(trimmed.replaceAll(',', '.')) ?? 0.0;
}

/// Clean iOS-style Keyboard Accessory Bar (`Selesai ✓`) so numeric keyboards
/// on iPhone always have an immediate Done / Dismiss button right above the keypad.
class IosKeyboardDoneBar extends StatelessWidget {
  final String label;
  final VoidCallback? onDone;

  const IosKeyboardDoneBar({
    super.key,
    this.label = 'Selesai',
    this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;
    if (!keyboardVisible) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: const BoxDecoration(
        color: AppColors.monzoSurface,
        border: Border(
          top: BorderSide(color: AppColors.monzoBorder, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.keyboard_hide_rounded,
            size: 16,
            color: AppColors.monzoTextTertiary,
          ),
          const SizedBox(width: 6),
          const Text(
            'Ketuk di luar atau Selesai untuk tutup',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.monzoTextTertiary,
            ),
          ),
          const Spacer(),
          PressableScale(
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              onDone?.call();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.copilotBlue,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.check_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
