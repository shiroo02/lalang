import 'package:flutter/material.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import 'customer_account_screen.dart';
import 'favorites_screen.dart';
import 'home_customer_screen.dart';
import 'jelajahi_screen.dart';

/// Kerangka aplikasi Pelanggan: 4 tab (Home, Jelajahi, Tersimpan, Akun).
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  late int _index = widget.initialIndex;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeCustomerScreen(embedded: true, onSwitchTab: _go),
          const JelajahiScreen(),
          FavoritesScreen(onExplore: () => _go(1)),
          CustomerAccountScreen(onOpenFavorites: () => _go(2)),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: _go,
        items: const [
          AppNavItem(icon: Icons.home_outlined, label: 'Home'),
          AppNavItem(icon: Icons.explore_outlined, label: 'Jelajahi'),
          AppNavItem(icon: Icons.bookmark_border, label: 'Tersimpan'),
          AppNavItem(icon: Icons.person_outline, label: 'Akun'),
        ],
      ),
    );
  }
}
