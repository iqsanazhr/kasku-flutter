import 'dart:ui';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'apple_components.dart';

class SplitNavTabItem {
  final String id;
  final String tooltip;
  final IconData selectedIcon;
  final IconData unselectedIcon;

  const SplitNavTabItem({
    required this.id,
    required this.tooltip,
    required this.selectedIcon,
    required this.unselectedIcon,
  });
}

const List<SplitNavTabItem> copilotSplitTabs = [
  SplitNavTabItem(
    id: 'dashboard',
    tooltip: 'Beranda',
    selectedIcon: Icons.home_rounded,
    unselectedIcon: Icons.home_outlined,
  ),
  SplitNavTabItem(
    id: 'transactions',
    tooltip: 'Riwayat',
    selectedIcon: Icons.swap_horiz_rounded,
    unselectedIcon: Icons.swap_horiz_rounded,
  ),
  SplitNavTabItem(
    id: 'insights',
    tooltip: 'Tren',
    selectedIcon: Icons.trending_up_rounded,
    unselectedIcon: Icons.trending_up_rounded,
  ),
  SplitNavTabItem(
    id: 'settings',
    tooltip: 'Setelan',
    selectedIcon: Icons.settings_rounded,
    unselectedIcon: Icons.settings_outlined,
  ),
];

/// Opsi C: Split Frosted Dock (Left) + Detached Cobalt Action Orb (Right)
/// Built with Copilot Money glassmorphism and /emil-design-eng tactile press scale.
class CopilotSplitNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onPrimaryActionTap;
  final VoidCallback onScanActionTap;

  const CopilotSplitNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onPrimaryActionTap,
    required this.onScanActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          children: [
            // LEFT: Compact Frosted Glass Pill Dock (4 crisp icon tabs)
            Expanded(
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: AppColors.copilotCardShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.90),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: AppColors.monzoCardBorder,
                          width: 0.7,
                        ),
                      ),
                      child: Row(
                        children: List.generate(copilotSplitTabs.length, (index) {
                          final tab = copilotSplitTabs[index];
                          final isSelected = index == currentIndex;
                          final color = isSelected
                              ? AppColors.copilotBlue
                              : AppColors.monzoTextTertiary;

                          return Expanded(
                            child: PressableScale(
                              pressedScale: 0.92,
                              onTap: () => onTabSelected(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: EmilCurves.iosDrawer,
                                height: double.infinity,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.copilotBlueSoft
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(26),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isSelected
                                          ? tab.selectedIcon
                                          : tab.unselectedIcon,
                                      color: color,
                                      size: 22,
                                    ),
                                    const SizedBox(height: 2),
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 160),
                                      curve: EmilCurves.easeOut,
                                      width: isSelected ? 14 : 0,
                                      height: 2.5,
                                      decoration: BoxDecoration(
                                        color: AppColors.copilotBlue,
                                        borderRadius: BorderRadius.circular(100),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // RIGHT: Detached Cobalt Action Orb (+ Catat Kas / Long-press Scan Struk)
            Tooltip(
              message: 'Catat Kas (Tahan untuk Scan Struk)',
              child: GestureDetector(
                onLongPress: onScanActionTap,
                child: PressableScale(
                  pressedScale: 0.93,
                  onTap: onPrimaryActionTap,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.monzoCoralGradient,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x38437CEF),
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                        BoxShadow(
                          color: Color(0x1F2A5BC4),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 28,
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
