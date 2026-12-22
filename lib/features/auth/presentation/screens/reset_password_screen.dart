import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import 'role_selection_screen.dart';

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
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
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
        backgroundColor: AppColors.pageBg,
        body: Column(
          children: [
            const ScreenHeader(
              showBack: false,
              title: 'Atur Ulang Kata Sandi',
              subtitle: 'Lalang · Buat kata sandi baru',
            ),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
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
                        fillColor: Colors.white,
                        borderColor: AppColors.border,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Kata sandi baru wajib diisi';
                          if (v.length < 8) return 'Minimal 8 karakter';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Konfirmasi Kata Sandi Baru',
                        hint: 'Masukkan ulang kata sandi baru',
                        prefixIcon: Icons.lock_outline,
                        controller: _confirm,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                        fillColor: Colors.white,
                        borderColor: AppColors.border,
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
            ),
          ],
        ),
      ),
    );
  }
}
