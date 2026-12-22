import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/backend/auth_service.dart';
import '../../../../core/session/profile_store.dart';

/// Ubah kata sandi: sandi lama, sandi baru (min. 8 karakter), konfirmasi.
/// TODO: implement backend — verifikasi sandi lama & ganti sandi di server.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    // Sandi lama diverifikasi dulu, baru sandi baru disimpan di server.
    final error = await AuthService.changePassword(
      email: ProfileStore.instance.email,
      current: _current.text,
      next: _new.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Kata sandi berhasil diubah')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Ubah Kata Sandi',
            subtitle: 'Lalang · Jaga keamanan akunmu',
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
                      label: 'Kata Sandi Saat Ini',
                      hint: 'Masukkan kata sandi saat ini',
                      prefixIcon: Icons.lock_outline,
                      controller: _current,
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Kata sandi saat ini wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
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
                        if (v == null || v.isEmpty) {
                          return 'Kata sandi baru wajib diisi';
                        }
                        if (v.length < 8) return 'Minimal 8 karakter';
                        if (v == _current.text) {
                          return 'Harus berbeda dari kata sandi saat ini';
                        }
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
                        if (v == null || v.isEmpty) {
                          return 'Konfirmasi kata sandi wajib diisi';
                        }
                        if (v != _new.text) return 'Kata sandi tidak sama';
                        return null;
                      },
                    ),
                    const SizedBox(height: 28),
                    PrimaryButton(
                      label: 'Ubah Kata Sandi',
                      isLoading: _saving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
