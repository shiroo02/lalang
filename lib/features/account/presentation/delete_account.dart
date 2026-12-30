import 'package:flutter/material.dart';

import '../../../app/app_navigator.dart';
import '../../../core/widgets/confirm_dialog.dart';

/// Hapus akun sendiri: dua kali konfirmasi, lalu layar terkunci sampai selesai.
Future<void> confirmDeleteAccount(
  BuildContext context, {
  required bool mitra,
}) async {
  final sure = await showConfirmDialog(
    context,
    icon: Icons.delete_outline,
    title: 'Hapus akun?',
    message: mitra
        ? 'Profil, semua lapak, foto, favorit, dan ulasanmu ikut terhapus '
            'permanen.'
        : 'Profil, foto, favorit, dan ulasanmu ikut terhapus permanen. Bila '
            'punya lapak, lapaknya juga terhapus.',
    confirmLabel: 'Lanjutkan',
    danger: true,
  );
  if (!sure || !context.mounted) return;

  final verySure = await showConfirmDialog(
    context,
    icon: Icons.warning_amber_rounded,
    title: 'Yakin hapus permanen?',
    message: 'Akun dan semua datanya tidak bisa dikembalikan setelah dihapus.',
    confirmLabel: 'Hapus Permanen',
    danger: true,
  );
  if (!verySure || !context.mounted) return;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(
        child: CircularProgressIndicator(semanticsLabel: 'Menghapus akun'),
      ),
    ),
  );
  final error = await AppNavigator.deleteAccount(context);
  // Berhasil: seluruh layar sudah diganti layar awal.
  if (error == null || !context.mounted) return;
  Navigator.pop(context); // lingkaran memuat
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'Akun belum terhapus. $error'
        '${mitra ? ' Sebagian foto mungkin sudah terhapus.' : ''}',
      ),
    ),
  );
}
