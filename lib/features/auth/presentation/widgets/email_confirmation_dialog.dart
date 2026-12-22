import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Dialog saat Supabase meminta konfirmasi email sebelum akun bisa dipakai.
/// Mengembalikan setelah pengguna menekan tombol (lanjut ke layar Masuk).
Future<void> showEmailConfirmationDialog(BuildContext context, String email) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text(
        'Cek emailmu',
        style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy),
      ),
      content: Text(
        'Kami mengirim tautan konfirmasi ke ${email.trim()}. Buka tautan itu '
        'terlebih dahulu, lalu masuk dengan akunmu.',
        style: const TextStyle(height: 1.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(
            'Ke layar Masuk',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
