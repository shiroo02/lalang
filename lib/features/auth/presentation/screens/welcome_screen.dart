import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/hero_body.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../widgets/register_role_sheet.dart';
import 'login_screen.dart';

/// Layar awal: masuk, daftar, atau menjelajah sebagai tamu.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: HeroBody(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(
                height: 370,
                showMap: true,
                title: Text.rich(
                  TextSpan(
                    text: 'Yang kamu cari,\nternyata ',
                    children: [
                      TextSpan(
                        text: 'dekat.',
                        style: TextStyle(color: AppColors.accentOrangeLight),
                      ),
                    ],
                  ),
                ),
              ),
              ElevatedFormCard(
                child: Column(
                  children: [
                    const Text(
                      'Temukan toko, UMKM, dan jasa tepercaya di sekitarmu. '
                      'Kebutuhan beres, tetangga ikut bertumbuh.',
                      style: TextStyle(
                        fontSize: AppText.body,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'Masuk',
                      trailingIcon: Icons.arrow_forward,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SecondaryButton(
                      label: 'Daftar',
                      onPressed: () => showRegisterRoleSheet(context),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => AppNavigator.enterAsGuest(context),
                      child: const Text(
                        'Jelajahi tanpa akun',
                        style: TextStyle(
                          fontSize: AppText.body,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Tetangga dekat. Banyak manfaat.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppText.caption,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
