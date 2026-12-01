import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'apple_components.dart';

class NavTabItem {
  final String id;
  final String title;
  final IconData selectedIcon;
  final IconData unselectedIcon;

  const NavTabItem({
    required this.id,
    required this.title,
    required this.selectedIcon,
    required this.unselectedIcon,
  });
}

const List<NavTabItem> kaskuNavTabs = [
  NavTabItem(
    id: 'dashboard',
    title: 'Home',
    selectedIcon: Icons.home_rounded,
    unselectedIcon: Icons.home_outlined,
  ),
  NavTabItem(
    id: 'transactions',
    title: 'Riwayat',
    selectedIcon: Icons.swap_horiz_rounded,
    unselectedIcon: Icons.swap_horiz_rounded,
  ),
  NavTabItem(
    id: 'scanner',
    title: 'Scan',
    selectedIcon: Icons.document_scanner_rounded,
    unselectedIcon: Icons.document_scanner_outlined,
  ),
  NavTabItem(
    id: 'insights',
    title: 'Tren',
    selectedIcon: Icons.trending_up_rounded,
    unselectedIcon: Icons.trending_up_rounded,
  ),
  NavTabItem(
    id: 'settings',
    title: 'Setelan',
    selectedIcon: Icons.settings_rounded,
    unselectedIcon: Icons.settings_outlined,
  ),
];

class TelegramLiquidGlassBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  const TelegramLiquidGlassBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: AppColors.telegramBorder, width: 0.6),
            boxShadow: AppColors.copilotCardShadow,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(kaskuNavTabs.length, (index) {
              final tab = kaskuNavTabs[index];
              final isSelected = index == currentIndex;
              final itemColor = isSelected
                  ? AppColors.copilotBlue
                  : AppColors.telegramInactive;

              return Expanded(
                child: PressableScale(
                  pressedScale: 0.94,
                  onTap: () => onTabSelected(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 170),
                    curve: EmilCurves.iosDrawer,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.copilotBlueSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(28), // Concentric: 36 - 6 = 30
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSelected ? tab.selectedIcon : tab.unselectedIcon,
                          color: itemColor,
                          size: 22,
                        ),
                        const SizedBox(height: 2.5),
                        Text(
                          tab.title,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            letterSpacing: 0.1,
                            color: itemColor,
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
    );
  }
}
