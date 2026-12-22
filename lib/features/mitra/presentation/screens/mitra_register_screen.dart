import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/models/user_role.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../auth/presentation/widgets/auth_link_row.dart';
import '../../data/lapak_store.dart';
import '../../models/business_type.dart';
import 'add_lapak_screen.dart';
import '../../../../app/app_navigator.dart';
import '../../../auth/presentation/widgets/email_confirmation_dialog.dart';

/// Pendaftaran Mitra (Penyedia UMKM/Jasa).
class MitraRegisterScreen extends StatefulWidget {
  const MitraRegisterScreen({super.key});

  @override
  State<MitraRegisterScreen> createState() => _MitraRegisterScreenState();
}

class _MitraRegisterScreenState extends State<MitraRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _waController = TextEditingController();
  final _passwordController = TextEditingController();

  BusinessType _type = BusinessType.fixed;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _waController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _loading = false;

  Future<void> _onContinue() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);

    // Buat akun Mitra (peran 'mitra') di server dulu; layar tidak berpindah
    // karena alur berlanjut ke pengisian lapak pertama.
    final result = await AppNavigator.register(
      context,
      role: UserRole.provider,
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      whatsapp: _waController.text.replaceAll(RegExp(r'[^0-9]'), ''),
      openApp: false,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (result.needsConfirmation) {
      await showEmailConfirmationDialog(context, _emailController.text);
      if (!mounted) return;
      _onLogin();
      return;
    }
    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error!)),
      );
      return;
    }

    // Akun Mitra baru mulai tanpa lapak.
    LapakStore.instance.startNewAccount();

    // Lanjut ke pengisian detail lapak pertama; setelah diajukan, langsung
    // masuk ke aplikasi Mitra.
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddLapakScreen(
          draftNumber: 1,
          type: _type,
          fromRegistration: true,
        ),
      ),
    );
  }

  void _onLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(role: UserRole.provider),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppBackButton(),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Penyedia UMKM/Jasa',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: Image.asset(
                        'assets/images/lalang_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.pin_drop,
                          color: AppColors.accentOrange,
                          size: 34,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Daftarkan Usaha Anda di Lalang',
                  style: TextStyle(
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Biar tetangga mudah menemukan usaha Anda.',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Nama Lengkap Pemilik',
                  hint: 'Masukkan nama lengkap',
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  fillColor: Colors.white,
                  borderColor: AppColors.border,
                  validator: (v) => Validators.required(v, field: 'Nama'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Email',
                  hint: 'nama@email.com',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  fillColor: Colors.white,
                  borderColor: AppColors.border,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Nomor WhatsApp aktif',
                  hint: '08xxxxxxxxxx',
                  controller: _waController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  fillColor: Colors.white,
                  borderColor: AppColors.border,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Kata Sandi',
                  hint: 'Minimal 8 karakter',
                  controller: _passwordController,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  fillColor: Colors.white,
                  borderColor: AppColors.border,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
                    if (v.length < 8) return 'Kata sandi minimal 8 karakter';
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                const Text(
                  'Pilih jenis usaha Anda',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                for (final type in BusinessType.values) ...[
                  _TypeCard(
                    type: type,
                    selected: _type == type,
                    onTap: () => setState(() => _type = type),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Lanjutkan Pendaftaran',
                  isLoading: _loading,
                  onPressed: _onContinue,
                ),
                const SizedBox(height: 14),
                Center(
                  child: AuthLinkRow(
                    prompt: 'Sudah punya akun?',
                    actionLabel: 'Masuk',
                    onTap: _onLogin,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final BusinessType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                type.icon,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    type.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 2,
                ),
              ),
              child: selected
                  ? Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
