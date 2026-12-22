import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/presentation/widgets/auth_link_row.dart';

/// Tampilan "Belum ada lapak favorit."
/// - Biasa: tombol "Mulai Menjelajah".
/// - Tamu (`.guest`): ajakan Daftar Akun / Masuk.
class FavoritesEmptyView extends StatelessWidget {
  const FavoritesEmptyView({super.key, required VoidCallback onExplore})
      : _onExplore = onExplore,
        _onRegister = null,
        _onLogin = null;

  const FavoritesEmptyView.guest({
    super.key,
    required VoidCallback onRegister,
    required VoidCallback onLogin,
  })  : _onExplore = null,
        _onRegister = onRegister,
        _onLogin = onLogin;

  final VoidCallback? _onExplore;
  final VoidCallback? _onRegister;
  final VoidCallback? _onLogin;

  bool get _isGuest => _onRegister != null;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 230,
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 200,
                    height: 200,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFF0F4FA),
                    ),
                  ),
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryLight.withValues(alpha: 0.8),
                    ),
                  ),
                  const Icon(
                    Icons.favorite_border,
                    size: 96,
                    color: Color(0xFFB4BDCB),
                  ),
                  const Positioned(
                    right: 34,
                    top: 40,
                    child: Icon(Icons.add, size: 20, color: Color(0xFFCBD5E6)),
                  ),
                  Positioned(left: 28, bottom: 60, child: _dot(8)),
                  Positioned(right: 52, bottom: 36, child: _dot(6)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Belum ada lapak favorit.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _isGuest
                  ? 'Daftar atau masuk untuk menyimpan UMKM dan jasa '
                      'andalanmu agar lebih mudah dicari nanti.'
                  : 'Simpan UMKM atau jasa andalanmu di sini agar lebih '
                      'mudah dicari nanti.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 28),
            if (_isGuest) ...[
              PrimaryButton(label: 'Daftar Akun', onPressed: _onRegister),
              const SizedBox(height: 14),
              AuthLinkRow(
                prompt: 'Sudah punya akun?',
                actionLabel: 'Masuk',
                onTap: _onLogin!,
              ),
            ] else
              PrimaryButton(label: 'Mulai Menjelajah', onPressed: _onExplore),
          ],
        ),
      ),
    );
  }

  Widget _dot(double size) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0xFFD5DDEB),
        ),
      );
}
