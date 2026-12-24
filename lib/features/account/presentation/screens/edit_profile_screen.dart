import 'package:flutter/material.dart';

import '../../../../core/session/profile_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/profile_widgets.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../auth/models/user_role.dart';
import 'change_password_screen.dart';

/// Edit profil: nama (semua), nomor WhatsApp (khusus Mitra). Email hanya
/// ditampilkan karena dipakai untuk masuk.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: ProfileStore.instance.name,
  );
  late final TextEditingController _wa = TextEditingController(
    text: ProfileStore.instance.whatsapp,
  );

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

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final error = await ProfileStore.instance.save(
      name: _name.text.trim(),
      whatsapp: _isProvider ? _wa.text.replaceAll(RegExp(r'[^0-9]'), '') : null,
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
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [
              const LalangHero(
                height: 0,
                showBack: true,
                title: Text('Edit Profil'),
                subtitle: 'Lalang · Perbarui data akunmu',
              ),
              ElevatedFormCard(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: InitialsAvatar(name: _name.text, size: 96)),
                      const SizedBox(height: 24),
                      AppTextField(
                        label: 'Nama Lengkap',
                        hint: 'Nama lengkap kamu',
                        prefixIcon: Icons.person_outline,
                        controller: _name,
                        keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            Validators.required(v, field: 'Nama lengkap'),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Email',
                        style: TextStyle(
                          fontSize: AppText.body,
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
                            const Icon(
                              Icons.mail_outline,
                              size: 22,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                ProfileStore.instance.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: AppText.body,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Email dipakai untuk masuk dan tidak bisa diubah di sini.',
                        style: TextStyle(
                          fontSize: AppText.caption,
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
                          validator: Validators.phone,
                        ),
                      ],
                      const SizedBox(height: 28),
                      PrimaryButton(
                        label: 'Simpan Perubahan',
                        trailingIcon: Icons.check,
                        isLoading: _saving,
                        onPressed: _save,
                      ),
                      const SizedBox(height: 12),
                      SecondaryButton(
                        label: 'Ubah Kata Sandi',
                        leadingIcon: Icons.lock_reset,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ChangePasswordScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
