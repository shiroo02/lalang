import 'package:flutter/material.dart';

import '../../../core/session/session_store.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../auth/presentation/screens/welcome_screen.dart';
import '../data/admin_store.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_moderation_screen.dart';
import 'screens/admin_more_screen.dart';
import 'screens/admin_users_screen.dart';
import 'screens/admin_verification_screen.dart';
import 'widgets/admin_widgets.dart';

/// Kerangka aplikasi Admin: Beranda, Verifikasi, Pengguna, Moderasi, Lainnya.
///
/// Hanya bisa dibuka lewat AppNavigator.enterAdmin. Jika sesi bukan admin
/// (mis. layar ini terbuka karena kesalahan), isinya TIDAK ditampilkan.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  static const int _more = 4;

  late int _index = widget.initialIndex;

  void _go(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    // Pengaman: area admin hanya untuk sesi admin.
    if (!SessionStore.instance.isAdmin) return const WelcomeScreen();

    return Scaffold(
      body: ListenableBuilder(
        listenable: AdminStore.instance,
        builder: (context, _) {
          final store = AdminStore.instance;
          if (store.loaded) {
            return IndexedStack(
              index: _index,
              children: [
                AdminDashboardScreen(onSwitchTab: _go),
                const AdminVerificationScreen(),
                const AdminUsersScreen(),
                const AdminModerationScreen(),
                const AdminMoreScreen(),
              ],
            );
          }
          // "Lainnya" tetap terbuka agar admin selalu bisa keluar.
          if (_index == _more) return const AdminMoreScreen();
          return AdminPage(
            title: 'Dashboard',
            pullRefresh: true,
            card: store.error == null
                ? const AdminNote('Memuat data...')
                : const AdminLoadError(),
          );
        },
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: _go,
        items: const [
          AppNavItem(icon: Icons.dashboard_outlined, label: 'Beranda'),
          AppNavItem(icon: Icons.verified_outlined, label: 'Verifikasi'),
          AppNavItem(icon: Icons.people_outline, label: 'Pengguna'),
          AppNavItem(icon: Icons.shield_outlined, label: 'Moderasi'),
          AppNavItem(icon: Icons.more_horiz, label: 'Lainnya'),
        ],
      ),
    );
  }
}
