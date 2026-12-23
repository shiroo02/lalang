import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../account/presentation/screens/edit_profile_screen.dart';
import '../../../auth/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_link_row.dart';
import '../../../support/presentation/screens/guide_screen.dart';
import '../../../support/presentation/screens/help_center_screen.dart';
import '../../../support/presentation/screens/privacy_policy_screen.dart';
import 'my_reviews_screen.dart';

/// Tab "Akun" untuk Pelanggan (versi login dan versi tamu).
class CustomerAccountScreen extends StatelessWidget {
  const CustomerAccountScreen({super.key, this.onOpenFavorites});

  /// Pindah ke tab Tersimpan.
  final VoidCallback? onOpenFavorites;

  void _comingSoon(BuildContext context, String name) {
    // TODO: implement — layar "$name" belum didesain.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name segera hadir')),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.logout,
      title: 'Keluar dari Lalang?',
      message: 'Kamu perlu masuk lagi untuk memakai akunmu.',
      confirmLabel: 'Ya, Keluar',
    );
    if (!confirmed || !context.mounted) return;

    // TODO: implement backend (sign out Supabase)
    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = SessionStore.instance.isLoggedIn;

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
                        if (loggedIn)
                          // TODO: implement backend (data profil dari server)
                          ListenableBuilder(
                            listenable: ProfileStore.instance,
                            builder: (context, _) => ProfileCard(
                              name: ProfileStore.instance.name,
                              email: ProfileStore.instance.email,
                              onEdit: () => _open(
                                context,
                                const EditProfileScreen(
                                  role: UserRole.customer,
                                ),
                              ),
                            ),
                          )
                        else
                          const _GuestCard(),
                        const SizedBox(height: 16),
                        MenuListCard(
                          items: [
                            if (loggedIn) ...[
                              MenuItemData(
                                icon: Icons.favorite_border,
                                title: 'Lapak Favorit Saya',
                                onTap: () => onOpenFavorites != null
                                    ? onOpenFavorites!()
                                    : _comingSoon(context, 'Lapak Favorit'),
                              ),
                              MenuItemData(
                                icon: Icons.star_border,
                                title: 'Ulasan Saya',
                                onTap: () =>
                                    _open(context, const MyReviewsScreen()),
                              ),
                            ],
                            MenuItemData(
                              icon: Icons.description_outlined,
                              title: 'Panduan Memakai Lalang',
                              onTap: () => _open(context, const GuideScreen()),
                            ),
                            MenuItemData(
                              icon: Icons.shield_outlined,
                              title: 'Kebijakan Privasi',
                              onTap: () =>
                                  _open(context, const PrivacyPolicyScreen()),
                            ),
                            MenuItemData(
                              icon: Icons.headset_mic_outlined,
                              title: 'Pusat Bantuan',
                              onTap: () =>
                                  _open(context, const HelpCenterScreen()),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (loggedIn) ...[
                          const SizedBox(height: 24),
                          DangerOutlinedButton(
                            label: 'Keluar',
                            onPressed: () => _logout(context),
                          ),
                        ],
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

/// Kartu ajakan daftar / masuk untuk tamu (di atas daftar menu).
class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, Tamu!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Kamu sedang menjelajah tanpa akun.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Daftar atau masuk untuk menyimpan lapak favorit dan memakai '
            'semua pilihan radius scan.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Daftar Akun',
            onPressed: () => AppNavigator.openRegister(context),
          ),
          const SizedBox(height: 10),
          Center(
            child: AuthLinkRow(
              prompt: 'Sudah punya akun?',
              actionLabel: 'Masuk',
              onTap: () => AppNavigator.openLogin(context),
            ),
          ),
        ],
      ),
    );
  }
}
