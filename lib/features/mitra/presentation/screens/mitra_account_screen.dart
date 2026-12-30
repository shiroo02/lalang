import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../account/presentation/delete_account.dart';
import '../../../account/presentation/screens/change_password_screen.dart';
import '../../../account/presentation/screens/edit_profile_screen.dart';
import '../../../auth/models/user_role.dart';
import '../../../support/presentation/screens/guide_screen.dart';
import '../../../support/presentation/screens/help_center_screen.dart';
import '../../../support/presentation/screens/privacy_policy_screen.dart';
import '../../../support/presentation/screens/terms_screen.dart';
import 'address_settings_screen.dart';

/// Tab "Akun" untuk Mitra.
class MitraAccountScreen extends StatelessWidget {
  const MitraAccountScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.logout,
      title: 'Keluar dari Lalang?',
      message: 'Kamu perlu masuk lagi untuk mengelola lapakmu.',
      confirmLabel: 'Ya, Keluar',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;

    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: HeroBody(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(title: Text('Akun Saya')),
              ElevatedFormCard(
                child: ListenableBuilder(
                  listenable: ProfileStore.instance,
                  builder: (context, _) => ProfileSummary(
                    name: ProfileStore.instance.name,
                    email: ProfileStore.instance.email,
                    badge: 'Mitra',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    MenuListCard(
                      items: [
                        MenuItemData(
                          icon: Icons.edit_outlined,
                          title: 'Edit Profil',
                          onTap: () => _open(
                            context,
                            const EditProfileScreen(role: UserRole.provider),
                          ),
                        ),
                        MenuItemData(
                          icon: Icons.lock_outline,
                          title: 'Ubah Kata Sandi',
                          onTap: () =>
                              _open(context, const ChangePasswordScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.map_outlined,
                          title: 'Alamat & Titik Lokasi Bawaan',
                          onTap: () =>
                              _open(context, const AddressSettingsScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.delete_outline,
                          title: 'Hapus Akun',
                          onTap: () =>
                              confirmDeleteAccount(context, mitra: true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    MenuListCard(
                      items: [
                        MenuItemData(
                          icon: Icons.menu_book_outlined,
                          title: 'Panduan Menjadi Mitra',
                          onTap: () => _open(context, const GuideScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.help_outline,
                          title: 'Bantuan Pusat (Hubungi Admin)',
                          onTap: () => _open(context, const HelpCenterScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.shield_outlined,
                          title: 'Kebijakan Privasi',
                          onTap: () =>
                              _open(context, const PrivacyPolicyScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.description_outlined,
                          title: 'Ketentuan Layanan',
                          onTap: () => _open(context, const TermsScreen()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DangerOutlinedButton(
                      label: 'Keluar',
                      onPressed: () => _logout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
