import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_back_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/lalang_brand.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../app/app_navigator.dart';
import '../../models/user_role.dart';
import '../widgets/auth_link_row.dart';
import '../widgets/forgot_password_sheet.dart';
import '../../../mitra/presentation/screens/mitra_register_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.role = UserRole.customer});

  /// Peran yang dipilih di layar Pilih Peran (menentukan tujuan setelah masuk).
  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _loading = false;

  Future<void> _onLogin() async {
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);

    // Peran dibaca dari akun di server. Akun admin otomatis ke dashboard
    // admin, apa pun peran yang dipilih.
    final error = await AppNavigator.signIn(
      context,
      chosenRole: widget.role,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) return; // berhasil: layar sudah diganti
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _onGoogleSignIn() {
    // TODO: implement backend
  }

  void _onForgotPassword() => ForgotPasswordSheet.show(context);

  // Peran sudah diketahui (dari Pilih Peran / mode tamu), jadi langsung ke
  // form daftar yang sesuai. pushReplacement agar tumpukan tidak menumpuk.
  void _onRegister() {
    final Widget next = widget.role == UserRole.provider
        ? const MitraRegisterScreen()
        : RegisterScreen(role: widget.role);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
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
                const SizedBox(height: 32),
                const Text(
                  'Halo, selamat datang!',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Masuk dan temukan banyak hal baik di sekitar tempat tinggalmu.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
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
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Kata sandi',
                  hint: 'Masukkan kata sandi',
                  prefixIcon: Icons.lock_outline,
                  controller: _passwordController,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: Validators.password,
                  onFieldSubmitted: (_) => _onLogin(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _onForgotPassword,
                    child: const Text(
                      'Lupa kata sandi?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  label: 'Masuk',
                  trailingIcon: Icons.arrow_forward,
                  isLoading: _loading,
                  onPressed: _onLogin,
                ),
                const SizedBox(height: 24),
                const _OrDivider(),
                const SizedBox(height: 24),
                _GoogleButton(onPressed: _onGoogleSignIn),
                const SizedBox(height: 28),
                Center(
                  child: AuthLinkRow(
                    prompt: 'Baru di Lalang?',
                    actionLabel: 'Daftar sekarang',
                    onTap: _onRegister,
                  ),
                ),
                const SizedBox(height: 28),
                // TODO: sambungkan ke halaman Ketentuan Layanan & Kebijakan Privasi
                const Center(
                  child: Text.rich(
                    TextSpan(
                      text: 'Dengan melanjutkan, kamu menyetujui ',
                      children: [
                        TextSpan(
                          text: 'Ketentuan Layanan',
                          style: TextStyle(color: AppColors.primary),
                        ),
                        TextSpan(text: ' dan '),
                        TextSpan(
                          text: 'Kebijakan Privasi',
                          style: TextStyle(color: AppColors.primary),
                        ),
                        TextSpan(text: ' kami.'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: AppColors.textSecondary,
                    ),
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'atau masuk dengan',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Ganti dengan logo Google resmi (SVG/PNG) saat tahap polish.
            Text(
              'G',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Lanjutkan dengan Google',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
