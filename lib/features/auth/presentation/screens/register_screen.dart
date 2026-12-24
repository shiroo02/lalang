import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/user_role.dart';
import '../../../../app/app_navigator.dart';
import '../widgets/auth_link_row.dart';
import 'login_screen.dart';
import '../widgets/email_confirmation_dialog.dart';
import '../widgets/terms_consent_field.dart';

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
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(
                height: 220,
                showBack: true,
                title: Text('Daftar Akun Baru'),
                subtitle:
                    'Bergabunglah untuk mulai menjelajah UMKM dan jasa di sekitarmu.',
              ),
              ElevatedFormCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        label: 'Nama Lengkap',
                        hint: 'Nama lengkap kamu',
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
                        hint: 'Ulangi kata sandi',
                        prefixIcon: Icons.lock_outline,
                        controller: _confirmController,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        validator: (v) =>
                            Validators.confirmPassword(v, _passwordController.text),
                        onFieldSubmitted: (_) => _onRegister(),
                      ),
                      const SizedBox(height: 12),
                      const TermsConsentField(),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: 'Daftar Sekarang',
                        trailingIcon: Icons.arrow_forward,
                        isLoading: _loading,
                        onPressed: _onRegister,
                      ),
                    ],
                  ),
                ),
              ),
              Center(
                child: AuthLinkRow(
                  prompt: 'Sudah punya akun?',
                  actionLabel: 'Masuk',
                  onTap: _onLogin,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
