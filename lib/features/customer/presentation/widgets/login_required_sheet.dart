import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';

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
    final choice = await AppSheet.show<_Choice>(
      context,
      Builder(
        builder: (ctx) => AppSheet(
          child: Center(
            child: EmptyState(
              icon: icon,
              title: title,
              message: message,
              actions: [
                PrimaryButton(
                  label: 'Daftar Akun',
                  trailingIcon: Icons.arrow_forward,
                  onPressed: () => Navigator.pop(ctx, _Choice.register),
                ),
                SecondaryButton(
                  label: 'Sudah punya akun? Masuk',
                  onPressed: () => Navigator.pop(ctx, _Choice.login),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text(
                    'Nanti saja',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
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
