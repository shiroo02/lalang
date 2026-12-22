import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Bottom navigation Mitra: Home, Lapak Saya, Statistik, Akun.
class MitraBottomNav extends StatelessWidget {
  const MitraBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: AppColors.primaryLight,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
        ),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, color: AppColors.textSecondary),
            selectedIcon: Icon(Icons.home_outlined, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined,
                color: AppColors.textSecondary),
            selectedIcon:
                Icon(Icons.storefront_outlined, color: AppColors.primary),
            label: 'Lapak Saya',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart, color: AppColors.textSecondary),
            selectedIcon: Icon(Icons.bar_chart, color: AppColors.primary),
            label: 'Statistik',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, color: AppColors.textSecondary),
            selectedIcon: Icon(Icons.person_outline, color: AppColors.primary),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
