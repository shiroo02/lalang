import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../account/presentation/screens/change_password_screen.dart';
import '../../../account/presentation/screens/edit_profile_screen.dart';
import '../../../auth/models/user_role.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';
import 'admin_category_screen.dart';
import 'admin_export_screen.dart';
import 'admin_info_screen.dart';

/// Tab "Lainnya": konten, kategori, ekspor, dan akun admin.
class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.logout,
      title: 'Keluar dari Lalang Admin?',
      message: 'Kamu perlu masuk lagi untuk mengelola layanan.',
      confirmLabel: 'Ya, Keluar',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      title: 'Lainnya',
      subtitle: 'Pengaturan konten, kategori, dan akun admin.',
      card: ListenableBuilder(
        listenable: ProfileStore.instance,
        builder: (context, _) => ProfileSummary(
          name: ProfileStore.instance.name,
          email: ProfileStore.instance.email,
          badge: 'Administrator',
        ),
      ),
      children: [
        // Tanpa data termuat, daftar di dalamnya akan tampak kosong.
        if (AdminStore.instance.loaded)
          MenuListCard(
            items: [
              MenuItemData(
                icon: Icons.article_outlined,
                title: 'Informasi Aplikasi',
                subtitle: 'Artikel, bantuan, panduan, kebijakan',
                onTap: () => _open(context, const AdminInfoScreen()),
              ),
              MenuItemData(
                icon: Icons.category_outlined,
                title: 'Kategori usaha',
                subtitle: 'Kelola ikon dan daftar kategori',
                onTap: () => _open(context, const AdminCategoryScreen()),
              ),
              MenuItemData(
                icon: Icons.download_outlined,
                title: 'Ekspor data',
                subtitle: 'Unduh rekap Excel atau PDF',
                onTap: () => _open(context, const AdminExportScreen()),
              ),
            ],
          ),
        MenuListCard(
          items: [
            MenuItemData(
              icon: Icons.edit_outlined,
              title: 'Edit Profil',
              onTap: () => _open(
                context,
                // Selain mitra, layar ini hanya memuat nama dan email.
                const EditProfileScreen(role: UserRole.customer),
              ),
            ),
            MenuItemData(
              icon: Icons.lock_outline,
              title: 'Ubah Kata Sandi',
              onTap: () => _open(context, const ChangePasswordScreen()),
            ),
          ],
        ),
        DangerOutlinedButton(
          label: 'Keluar',
          onPressed: () => _logout(context),
        ),
      ],
    );
  }
}
