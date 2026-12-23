import 'package:flutter/material.dart';

import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/backend/auth_service.dart';

/// Bottom sheet "Lupa Kata Sandi?".
/// Pakai: `ForgotPasswordSheet.show(context);`
class ForgotPasswordSheet extends StatefulWidget {
  const ForgotPasswordSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppSheet.show<void>(context, const ForgotPasswordSheet());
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
    return AppSheet(
      title: 'Lupa Kata Sandi?',
      subtitle: 'Masukkan email yang terdaftar. Kami akan mengirimkan tautan '
          'untuk mengatur ulang kata sandi Anda.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextField(
              label: 'Email',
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
              trailingIcon: Icons.arrow_forward,
              isLoading: _sending,
              onPressed: _onSendResetLink,
            ),
          ],
        ),
      ),
    );
  }
}
