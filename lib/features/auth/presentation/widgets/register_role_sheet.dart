import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../mitra/presentation/screens/mitra_register_screen.dart';
import '../../models/user_role.dart';
import '../screens/register_screen.dart';

/// Sheet "Daftar sebagai", lalu membuka form daftar sesuai pilihan.
/// [replace] mengganti layar sekarang agar Masuk ↔ Daftar tidak menumpuk.
Future<void> showRegisterRoleSheet(
  BuildContext context, {
  bool replace = false,
}) async {
  final role = await AppSheet.show<UserRole>(context, const _RegisterRoleSheet());
  if (role == null || !context.mounted) return;

  final route = MaterialPageRoute<void>(
    // Mitra punya form pendaftaran sendiri (jenis usaha, WhatsApp, dst.).
    builder: (_) => role == UserRole.provider
        ? const MitraRegisterScreen()
        : RegisterScreen(role: role),
  );
  if (replace) {
    Navigator.pushReplacement(context, route);
  } else {
    Navigator.push(context, route);
  }
}

class _RegisterRoleSheet extends StatefulWidget {
  const _RegisterRoleSheet();

  @override
  State<_RegisterRoleSheet> createState() => _RegisterRoleSheetState();
}

class _RegisterRoleSheetState extends State<_RegisterRoleSheet> {
  UserRole _role = UserRole.customer;

  @override
  Widget build(BuildContext context) {
    return AppSheet(
      title: 'Daftar sebagai',
      child: Column(
        children: [
          _RoleCard(
            icon: Icons.shopping_bag_outlined,
            title: 'Pelanggan',
            subtitle: 'Cari toko, UMKM, dan jasa di sekitarmu.',
            selected: _role == UserRole.customer,
            onTap: () => setState(() => _role = UserRole.customer),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            icon: Icons.storefront_outlined,
            title: 'Penyedia UMKM/Jasa',
            subtitle: 'Daftarkan toko, UMKM, atau jasa untuk ditemukan.',
            selected: _role == UserRole.provider,
            onTap: () => setState(() => _role = UserRole.provider),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Lanjutkan',
            trailingIcon: Icons.arrow_forward,
            onPressed: () => Navigator.pop(context, _role),
          ),
        ],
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
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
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
                        fontSize: AppText.button,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: AppText.caption,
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
      ),
    );
  }
}
