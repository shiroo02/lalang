import 'package:flutter/material.dart';

import '../../../app/app_navigator.dart';
import '../../../core/session/session_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../auth/presentation/screens/role_selection_screen.dart';
import '../data/admin_store.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/admin_export_screen.dart';
import 'screens/admin_info_screen.dart';
import 'screens/admin_moderation_screen.dart';
import 'screens/admin_users_screen.dart';
import 'screens/admin_verification_screen.dart';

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
  late int _index = widget.initialIndex;

  void _go(int index) => setState(() => _index = index);

  void _openExport() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminExportScreen()),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.logout,
      title: 'Keluar dari Lalang Admin?',
      message: 'Kamu perlu masuk lagi untuk mengelola layanan.',
      confirmLabel: 'Ya, Keluar',
    );
    if (!confirmed || !mounted) return;
    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    // Pengaman: area admin hanya untuk sesi admin.
    if (!SessionStore.instance.isAdmin) return const RoleSelectionScreen();

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
              child: Row(
                children: [
                  const Text(
                    'Lalang Admin',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Muat ulang data',
                    onPressed: AdminStore.instance.load,
                    icon: const Icon(Icons.refresh, size: 20),
                    color: AppColors.primary,
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Menu admin',
                    onSelected: (v) => v == 'export' ? _openExport() : _logout(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'export',
                        child: Row(
                          children: [
                            Icon(Icons.download_outlined, size: 20),
                            SizedBox(width: 10),
                            Text('Ekspor data'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'logout',
                        child: Row(
                          children: [
                            Icon(Icons.logout, size: 20),
                            SizedBox(width: 10),
                            Text('Keluar'),
                          ],
                        ),
                      ),
                    ],
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Administrator',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Icon(Icons.expand_more,
                              size: 18, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: AdminStore.instance,
                builder: (context, _) {
                  final store = AdminStore.instance;
                  return Column(
                    children: [
                      SizedBox(
                        height: 3,
                        child: store.working
                            ? const LinearProgressIndicator()
                            : null,
                      ),
                      if (store.error != null)
                        ListTile(
                          leading: const Icon(Icons.cloud_off_outlined,
                              color: AppColors.error),
                          title: Text(store.error!),
                          trailing: TextButton(
                            onPressed: store.load,
                            child: const Text('Coba Lagi'),
                          ),
                        ),
                      if (store.loaded)
                        Expanded(
                          child: IndexedStack(
                            index: _index,
                            children: [
                              AdminDashboardScreen(onSwitchTab: _go),
                              const AdminVerificationScreen(),
                              const AdminUsersScreen(),
                              const AdminModerationScreen(),
                              const AdminInfoScreen(),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          height: 72,
          indicatorColor: AppColors.primaryLight,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11.5,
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
              icon: Icon(Icons.grid_view, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.grid_view, color: AppColors.primary),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.verified_user_outlined,
                  color: AppColors.textSecondary),
              selectedIcon:
                  Icon(Icons.verified_user_outlined, color: AppColors.primary),
              label: 'Verifikasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline, color: AppColors.textSecondary),
              selectedIcon:
                  Icon(Icons.people_outline, color: AppColors.primary),
              label: 'Pengguna',
            ),
            NavigationDestination(
              icon: Icon(Icons.flag_outlined, color: AppColors.textSecondary),
              selectedIcon: Icon(Icons.flag_outlined, color: AppColors.primary),
              label: 'Moderasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.article_outlined,
                  color: AppColors.textSecondary),
              selectedIcon:
                  Icon(Icons.article_outlined, color: AppColors.primary),
              label: 'Lainnya',
            ),
          ],
        ),
      ),
    );
  }
}
