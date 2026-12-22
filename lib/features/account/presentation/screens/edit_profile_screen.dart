import 'package:flutter/material.dart';

import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../auth/models/user_role.dart';
import 'change_password_screen.dart';

/// Edit profil: nama (semua), nomor WhatsApp (khusus Mitra). Email hanya
/// ditampilkan karena dipakai untuk masuk.
/// TODO: implement backend — simpan perubahan ke Supabase.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: ProfileStore.instance.name);
  late final TextEditingController _wa =
      TextEditingController(text: ProfileStore.instance.whatsapp);

  bool get _isProvider => widget.role == UserRole.provider;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _wa.dispose();
    super.dispose();
  }

  String get _initials {
    final parts =
        _name.text.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final text = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return text.isEmpty ? '?' : text;
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final error = await ProfileStore.instance.save(
      name: _name.text.trim(),
      whatsapp:
          _isProvider ? _wa.text.replaceAll(RegExp(r'[^0-9]'), '') : null,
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
      const SnackBar(content: Text('Profil berhasil diperbarui')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      bottomNavigationBar: keyboardOpen
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: PrimaryButton(
                  label: 'Simpan Perubahan',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ),
            ),
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Edit Profil',
            subtitle: 'Lalang · Perbarui data akunmu',
          ),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          _initials,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppTextField(
                      label: 'Nama Lengkap',
                      hint: 'Masukkan nama lengkap kamu',
                      prefixIcon: Icons.person_outline,
                      controller: _name,
                      keyboardType: TextInputType.name,
                      textInputAction: TextInputAction.next,
                      fillColor: Colors.white,
                      borderColor: AppColors.border,
                      validator: (v) =>
                          Validators.required(v, field: 'Nama lengkap'),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Email',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.fieldFill,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mail_outline,
                              size: 22, color: AppColors.textSecondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              ProfileStore.instance.email,
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const Icon(Icons.lock_outline,
                              size: 18, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Email dipakai untuk masuk dan tidak bisa diubah di sini.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (_isProvider) ...[
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Nomor WhatsApp aktif',
                        hint: '08xxxxxxxxxx',
                        prefixIcon: Icons.chat_outlined,
                        controller: _wa,
                        keyboardType: TextInputType.phone,
                        fillColor: Colors.white,
                        borderColor: AppColors.border,
                        validator: Validators.phone,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ChangePasswordScreen(),
                          ),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.lock_reset,
                                  color: AppColors.textSecondary),
                              SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Ubah Kata Sandi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right,
                                  color: AppColors.textSecondary),
                            ],
                          ),
                        ),
                      ),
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
