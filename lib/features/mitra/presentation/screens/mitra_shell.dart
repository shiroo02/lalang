import 'package:flutter/material.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import 'mitra_account_screen.dart';
import 'mitra_dashboard_screen.dart';
import 'mitra_home_screen.dart';
import 'statistics_screen.dart';

/// Kerangka aplikasi Mitra: Home, Lapak Saya, Statistik, Akun.
class MitraShell extends StatefulWidget {
  const MitraShell({super.key, this.initialIndex = 0});

  /// 0 = Home, 1 = Lapak Saya, 2 = Statistik, 3 = Akun.
  final int initialIndex;

  @override
  State<MitraShell> createState() => _MitraShellState();
}

class _MitraShellState extends State<MitraShell> {
  late int _index = widget.initialIndex;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          MitraHomeScreen(onSwitchTab: _go),
          const MitraDashboardScreen(),
          const StatisticsScreen(),
          const MitraAccountScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: _go,
        items: const [
          AppNavItem(icon: Icons.home_outlined, label: 'Home'),
          AppNavItem(icon: Icons.storefront_outlined, label: 'Lapak Saya'),
          AppNavItem(icon: Icons.bar_chart, label: 'Statistik'),
          AppNavItem(icon: Icons.person_outline, label: 'Akun'),
        ],
      ),
    );
  }
}
