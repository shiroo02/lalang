import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import 'welcome_screen.dart';

/// Dibuka otomatis saat pengguna membuka tautan "reset sandi" dari email.
/// Setelah sandi baru tersimpan, sesi pemulihan ditutup dan pengguna masuk ulang.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _toStart(String message) async {
    try {
      await AuthService.signOut();
    } catch (_) {}
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final error = await AuthService.setNewPassword(_new.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    await _toStart('Kata sandi diperbarui. Silakan masuk dengan sandi baru.');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false, // hero mengisi area status bar
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              children: [
                const LalangHero(
                  height: 220,
                  title: Text('Atur Ulang Kata Sandi'),
                  subtitle: 'Buat kata sandi baru',
                ),
                ElevatedFormCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        AppTextField(
                          label: 'Kata Sandi Baru',
                          hint: 'Minimal 8 karakter',
                          prefixIcon: Icons.lock_outline,
                          controller: _new,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Kata sandi baru wajib diisi';
                            if (v.length < 8) return 'Minimal 8 karakter';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          label: 'Konfirmasi Kata Sandi Baru',
                          hint: 'Ulangi sandi baru',
                          prefixIcon: Icons.lock_outline,
                          controller: _confirm,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _save(),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Konfirmasi wajib diisi';
                            if (v != _new.text) return 'Kata sandi tidak sama';
                            return null;
                          },
                        ),
                        const SizedBox(height: 28),
                        PrimaryButton(
                          label: 'Simpan Kata Sandi',
                          trailingIcon: Icons.check,
                          isLoading: _saving,
                          onPressed: _save,
                        ),
                        TextButton(
                          onPressed: _saving ? null : () => _toStart('Atur ulang dibatalkan.'),
                          child: const Text('Batal'),
                        ),
                      ],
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
