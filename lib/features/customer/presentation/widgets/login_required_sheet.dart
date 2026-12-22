import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

enum _Choice { register, login }

/// Bottom sheet ajakan masuk/daftar untuk fitur yang dibatasi bagi tamu.
class LoginRequiredSheet {
  LoginRequiredSheet._();

  /// Menampilkan sheet; jika pengguna memilih, langsung membuka layar
  /// Daftar / Masuk.
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    IconData icon = Icons.lock_outline,
  }) async {
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
            const SizedBox(height: 22),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.primary, size: 26),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'Daftar Akun',
              onPressed: () => Navigator.pop(ctx, _Choice.register),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx, _Choice.login),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  'Nanti saja',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (choice == null || !context.mounted) return;
    if (choice == _Choice.register) {
      AppNavigator.openRegister(context);
    } else {
      AppNavigator.openLogin(context);
    }
  }
}

/// `true` jika pengguna sudah login. Jika tamu, tampilkan sheet ajakan masuk
/// dan kembalikan `false`.
Future<bool> requireLogin(
  BuildContext context, {
  required String title,
  required String message,
  IconData icon = Icons.lock_outline,
}) async {
  if (SessionStore.instance.isLoggedIn) return true;
  await LoginRequiredSheet.show(
    context,
    title: title,
    message: message,
    icon: icon,
  );
  return false;
}
