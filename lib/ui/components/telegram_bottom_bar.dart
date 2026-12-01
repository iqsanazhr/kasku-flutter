import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: AppColors.telegramBorder, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.14),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(kaskuNavTabs.length, (index) {
              final tab = kaskuNavTabs[index];
              final isSelected = index == currentIndex;
              final itemColor = isSelected
                  ? AppColors.telegramLightBlue
                  : AppColors.telegramInactive;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTabSelected(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.telegramActivePill
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isSelected ? tab.selectedIcon : tab.unselectedIcon,
                          color: itemColor,
                          size: 23,
                        ),
                        const SizedBox(height: 2.5),
                        Text(
                          tab.title,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w500,
                            letterSpacing: -0.2,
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
