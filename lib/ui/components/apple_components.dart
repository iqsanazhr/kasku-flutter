import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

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
    this.cornerRadius = 20,
    this.backgroundColor = AppColors.monzoSurface,
    this.borderColor = AppColors.monzoBorder,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(cornerRadius),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(cornerRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(cornerRadius),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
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
        color: AppColors.monzoTealLight,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.monzoTealBorder, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.monzoTeal, size: 14),
            const SizedBox(width: 6),
          ] else ...[
            const Text('✨', style: TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.monzoTeal,
              letterSpacing: 0.3,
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
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.monzoElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item == selectedItem;
          return Expanded(
            child: GestureDetector(
              onTap: () => onItemSelected(item),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.monzoSurface : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  labelProvider(item),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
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
