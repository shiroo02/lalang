import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/lalang_brand.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/user_role.dart';
import '../widgets/auth_link_row.dart';
import '../../../mitra/presentation/screens/mitra_register_screen.dart';
import '../../../../app/app_navigator.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole _selectedRole = UserRole.customer;

  void _onContinue() {
    // Mitra punya form pendaftaran sendiri (jenis usaha, WhatsApp, dst.).
    final Widget next = _selectedRole == UserRole.provider
        ? const MitraRegisterScreen()
        : RegisterScreen(role: _selectedRole);
    Navigator.push(context, MaterialPageRoute(builder: (_) => next));
  }

  void _onGuest() => AppNavigator.enterAsGuest(context);

  void _onLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen(role: _selectedRole)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: brand + tagline pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const LalangBrand(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Dari dekat, untuk kita',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite_border,
                        size: 18, color: AppColors.primary),
                    SizedBox(width: 6),
                    Text(
                      'KENALI SEKITAR, DUKUNG LOKAL',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 0.4,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Logo (letakkan file di assets/images/lalang_logo.png)
              Center(
                child: Image.asset(
                  'assets/images/lalang_logo.png',
                  height: 170,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    height: 170,
                    child: Icon(
                      Icons.pin_drop,
                      size: 96,
                      color: AppColors.accentOrange,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Headline
              const Text.rich(
                TextSpan(
                  text: 'Yang kamu cari,\nternyata ',
                  children: [
                    TextSpan(
                      text: 'dekat.',
                      style: TextStyle(color: AppColors.primary),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontSize: 30,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Temukan toko, UMKM, dan jasa tepercaya di sekitarmu. '
                'Kebutuhan beres, tetangga ikut bertumbuh.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),

              // Pilih peran
              const Text(
                'Pilih peranmu',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih peran yang tepat untuk melanjutkan ke langkah berikutnya.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.shopping_bag_outlined,
                title: 'Pelanggan',
                subtitle: 'Cari toko, UMKM, dan jasa di sekitarmu.',
                selected: _selectedRole == UserRole.customer,
                onTap: () => setState(() => _selectedRole = UserRole.customer),
              ),
              const SizedBox(height: 12),
              _RoleCard(
                icon: Icons.storefront_outlined,
                title: 'Penyedia UMKM/Jasa',
                subtitle: 'Daftarkan toko, UMKM, atau jasa untuk ditemukan.',
                selected: _selectedRole == UserRole.provider,
                onTap: () => setState(() => _selectedRole = UserRole.provider),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: 'Lanjutkan',
                trailingIcon: Icons.arrow_forward,
                onPressed: _onContinue,
              ),
              if (_selectedRole == UserRole.customer) ...[
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: _onGuest,
                    child: const Text(
                      'Jelajahi tanpa akun',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Center(
                child: AuthLinkRow(
                  prompt: 'Sudah punya akun?',
                  actionLabel: 'Masuk',
                  onTap: _onLogin,
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Tetangga dekat. Banyak manfaat.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 26,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 18, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
