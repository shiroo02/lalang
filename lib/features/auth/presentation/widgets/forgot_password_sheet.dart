import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/backend/auth_service.dart';

/// Bottom sheet "Lupa Kata Sandi?".
/// Pakai: `ForgotPasswordSheet.show(context);`
class ForgotPasswordSheet extends StatefulWidget {
  const ForgotPasswordSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true, // agar naik mengikuti keyboard
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => const ForgotPasswordSheet(),
    );
  }

  @override
  State<ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends State<ForgotPasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _sending = false;

  Future<void> _onSendResetLink() async {
    if (_sending || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);

    String? error;
    try {
      await AuthService.sendPasswordReset(_emailController.text);
    } catch (e) {
      error = AuthService.messageFor(e);
    }
    if (!mounted) return;
    setState(() => _sending = false);
    Navigator.pop(context);

    // Pesan sengaja netral: tidak membocorkan apakah email terdaftar.
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error ??
              'Jika emailnya terdaftar, tautan reset sudah dikirim. Cek kotak '
                  'masukmu.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Lupa Kata Sandi?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Masukkan email yang terdaftar. Kami akan mengirimkan tautan '
                  'untuk mengatur ulang kata sandi Anda.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _emailController,
                  hint: 'Masukkan email kamu',
                  prefixIcon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  validator: Validators.email,
                  onFieldSubmitted: (_) => _onSendResetLink(),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: 'Kirim Tautan Reset',
                  isLoading: _sending,
                  onPressed: _onSendResetLink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
