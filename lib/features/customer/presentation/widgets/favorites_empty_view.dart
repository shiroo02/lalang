import 'package:flutter/material.dart';

import '../../../../core/widgets/empty_state.dart';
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
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: Icons.favorite_border,
          title: 'Belum ada lapak favorit.',
          message: _isGuest
              ? 'Daftar atau masuk untuk menyimpan UMKM dan jasa '
                  'andalanmu agar lebih mudah dicari nanti.'
              : 'Simpan UMKM atau jasa andalanmu di sini agar lebih '
                  'mudah dicari nanti.',
          actions: [
            if (_isGuest) ...[
              PrimaryButton(label: 'Daftar Akun', onPressed: _onRegister),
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
}
