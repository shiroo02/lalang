import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/lalang_brand.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/user_role.dart';
import '../../../../app/app_navigator.dart';
import '../widgets/auth_link_row.dart';
import 'login_screen.dart';
import '../widgets/email_confirmation_dialog.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.role = UserRole.customer});

  /// Peran yang dipilih di layar sebelumnya (dipakai saat backend nanti).
  final UserRole role;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool _loading = false;

  Future<void> _onRegister() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);

    // Peran akun ('customer') ditentukan di sini; server yang menyimpannya.
    final result = await AppNavigator.register(
      context,
      role: widget.role,
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return; // berhasil: layar sudah diganti
    setState(() => _loading = false);

    if (result.needsConfirmation) {
      await showEmailConfirmationDialog(context, _emailController.text);
      if (!mounted) return;
      _onLogin();
    } else if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error!)),
      );
    }
  }

  void _onLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen(role: widget.role)),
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
                const AppBackButton(),
                const SizedBox(height: 28),
                const LalangBrand(),
                const SizedBox(height: 28),
                const Text(
                  'Daftar Akun Baru',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Bergabunglah untuk mulai menjelajah UMKM dan jasa di sekitarmu.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  label: 'Nama Lengkap',
                  hint: 'Masukkan nama lengkap kamu',
                  prefixIcon: Icons.person_outline,
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      Validators.required(v, field: 'Nama lengkap'),
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Email',
                  hint: 'Masukkan email kamu',
                  prefixIcon: Icons.mail_outline,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Kata Sandi',
                  hint: 'Masukkan kata sandi',
                  prefixIcon: Icons.lock_outline,
                  controller: _passwordController,
                  isPassword: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                ),
                const SizedBox(height: 18),
                AppTextField(
                  label: 'Konfirmasi Kata Sandi',
                  hint: 'Masukkan ulang kata sandi',
                  prefixIcon: Icons.lock_outline,
                  controller: _confirmController,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      Validators.confirmPassword(v, _passwordController.text),
                  onFieldSubmitted: (_) => _onRegister(),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Daftar Sekarang',
                  isLoading: _loading,
                  onPressed: _onRegister,
                ),
                const SizedBox(height: 20),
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
