import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/profile_store.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../account/presentation/delete_account.dart';
import '../../../account/presentation/screens/change_password_screen.dart';
import '../../../account/presentation/screens/edit_profile_screen.dart';
import '../../../auth/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_link_row.dart';
import '../../../support/presentation/screens/guide_screen.dart';
import '../../../support/presentation/screens/help_center_screen.dart';
import '../../../support/presentation/screens/privacy_policy_screen.dart';
import '../../../support/presentation/screens/terms_screen.dart';
import 'my_reviews_screen.dart';

/// Tab "Akun" untuk Pelanggan (versi login dan versi tamu).
class CustomerAccountScreen extends StatelessWidget {
  const CustomerAccountScreen({super.key, this.onOpenFavorites});

  /// Pindah ke tab Tersimpan.
  final VoidCallback? onOpenFavorites;

  void _comingSoon(BuildContext context, String name) {
    // TODO: implement — layar "$name" belum didesain.
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$name segera hadir')));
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
      danger: true,
    );
    if (!confirmed || !context.mounted) return;

    AppNavigator.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = SessionStore.instance.isLoggedIn;

    return Scaffold(
      backgroundColor: Colors.white,
      body: HeroBody(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(title: Text('Akun Saya')),
              ElevatedFormCard(
                child: loggedIn
                    ? ListenableBuilder(
                        listenable: ProfileStore.instance,
                        builder: (context, _) => ProfileSummary(
                          name: ProfileStore.instance.name,
                          email: ProfileStore.instance.email,
                          badge: 'Pelanggan',
                        ),
                      )
                    : const _GuestInvite(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Column(
                  children: [
                    if (loggedIn) ...[
                      MenuListCard(
                        items: [
                          MenuItemData(
                            icon: Icons.favorite_border,
                            title: 'Lapak Favorit Saya',
                            onTap: () => onOpenFavorites != null
                                ? onOpenFavorites!()
                                : _comingSoon(context, 'Lapak Favorit'),
                          ),
                          MenuItemData(
                            icon: Icons.rate_review_outlined,
                            title: 'Ulasan Saya',
                            onTap: () => _open(context, const MyReviewsScreen()),
                          ),
                          MenuItemData(
                            icon: Icons.edit_outlined,
                            title: 'Edit Profil',
                            onTap: () => _open(
                              context,
                              const EditProfileScreen(role: UserRole.customer),
                            ),
                          ),
                          MenuItemData(
                            icon: Icons.lock_outline,
                            title: 'Ubah Kata Sandi',
                            onTap: () =>
                                _open(context, const ChangePasswordScreen()),
                          ),
                          MenuItemData(
                            icon: Icons.delete_outline,
                            title: 'Hapus Akun',
                            onTap: () =>
                                confirmDeleteAccount(context, mitra: false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    MenuListCard(
                      items: [
                        MenuItemData(
                          icon: Icons.menu_book_outlined,
                          title: 'Panduan Memakai Lalang',
                          onTap: () => _open(context, const GuideScreen()),
                        ),
                        MenuItemData(
                          icon: Icons.help_outline,
                          title: 'Pusat Bantuan',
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
                    if (loggedIn) ...[
                      const SizedBox(height: 16),
                      DangerOutlinedButton(
                        label: 'Keluar',
                        onPressed: () => _logout(context),
                      ),
                    ],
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

/// Ajakan daftar / masuk untuk tamu (di atas daftar menu).
class _GuestInvite extends StatelessWidget {
  const _GuestInvite();

  @override
  Widget build(BuildContext context) {
    return Column(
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
                      fontSize: AppText.section,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Kamu sedang menjelajah tanpa akun.',
                    style: TextStyle(
                      fontSize: AppText.caption,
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
            fontSize: AppText.body,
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
    );
  }
}
