import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../account/presentation/screens/edit_profile_screen.dart';
import '../../../auth/models/user_role.dart';
import '../../../support/presentation/screens/help_center_screen.dart';
import '../../../support/presentation/screens/privacy_policy_screen.dart';
import 'address_settings_screen.dart';
import '../../../support/presentation/screens/guide_screen.dart';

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
    );
    if (!confirmed || !context.mounted) return;

    // TODO: implement backend (sign out Supabase)
    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(title: 'Akun Saya', titleSize: 26),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight - 40),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        ListenableBuilder(
                          listenable: ProfileStore.instance,
                          builder: (context, _) => ProfileCard(
                            name: ProfileStore.instance.name,
                            email: ProfileStore.instance.email,
                            onEdit: () => _open(
                              context,
                              const EditProfileScreen(role: UserRole.provider),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        MenuListCard(
                          items: [
                            MenuItemData(
                              icon: Icons.map_outlined,
                              title: 'Alamat & Titik Lokasi Bawaan',
                              onTap: () =>
                                  _open(context, const AddressSettingsScreen()),
                            ),
                            MenuItemData(
                              icon: Icons.description_outlined,
                              title: 'Panduan Menjadi Mitra',
                              onTap: () =>
                                  _open(context, const GuideScreen()),
                            ),
                            MenuItemData(
                              icon: Icons.shield_outlined,
                              title: 'Kebijakan Privasi',
                              onTap: () =>
                                  _open(context, const PrivacyPolicyScreen()),
                            ),
                            MenuItemData(
                              icon: Icons.headset_mic_outlined,
                              title: 'Bantuan Pusat (Hubungi Admin)',
                              onTap: () =>
                                  _open(context, const HelpCenterScreen()),
                            ),
                          ],
                        ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        DangerOutlinedButton(
                          label: 'Keluar',
                          onPressed: () => _logout(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
