import 'package:flutter/material.dart';

import '../core/backend/auth_service.dart';
import '../core/backend/backend.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text.dart';
import '../core/widgets/primary_button.dart';
import '../features/auth/auth_resolver.dart';
import '../features/auth/presentation/screens/welcome_screen.dart';
import 'app_navigator.dart';

/// Layar pertama: memeriksa konfigurasi dan memulihkan sesi login.
/// - Belum dikonfigurasi → petunjuk pengaturan.
/// - Ada sesi → langsung ke layar sesuai peran dari server.
/// - Tidak ada sesi → layar awal.
class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  late Future<Widget> _future = _resolve();

  Future<Widget> _resolve() async {
    if (!AppConfig.isConfigured || !Backend.isReady) {
      return SetupRequiredScreen(initError: Backend.initError);
    }

    final session = AuthService.currentSession;
    if (session == null) return const WelcomeScreen();

    try {
      final profile = await AuthService.fetchProfile(session.user.id);
      if (profile.isRestricted) {
        await AuthService.signOut();
        return const WelcomeScreen();
      }
      return AppNavigator.openSession(
        profile,
        AuthResolver.destinationFor(profile.role),
      );
    } catch (e) {
      return _RetryScreen(
        message: AuthService.messageFor(e),
        onRetry: () => setState(() => _future = _resolve()),
        onSignOut: () async {
          try {
            await AuthService.signOut();
          } catch (_) {}
          if (!mounted) return;
          setState(() => _future = Future.value(const WelcomeScreen()));
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data ?? const WelcomeScreen();
      },
    );
  }
}

class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key, this.initError});

  final Object? initError;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.settings_suggest_outlined,
                      size: 52, color: AppColors.primary),
                  const SizedBox(height: 16),
                  const Text(
                    'Server belum dikonfigurasi',
                    style: TextStyle(
                      fontSize: AppText.title,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Aplikasi membutuhkan alamat proyek Supabase. Salin '
                    'env.example.json menjadi env.json, isi SUPABASE_URL dan '
                    'SUPABASE_ANON_KEY, lalu jalankan ulang dengan:',
                    style: TextStyle(
                      fontSize: AppText.body,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.fieldFill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const SelectableText(
                      'flutter run -d chrome --dart-define-from-file=env.json',
                      style: TextStyle(fontFamily: 'monospace', fontSize: AppText.body),
                    ),
                  ),
                  if (initError != null) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Detail: $initError',
                      style: const TextStyle(
                        fontSize: AppText.caption,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Langkah lengkap ada di supabase/README.md.',
                    style: TextStyle(
                      fontSize: AppText.body,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RetryScreen extends StatelessWidget {
  const _RetryScreen({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined,
                    size: 52, color: AppColors.textSecondary),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    height: 1.5,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(label: 'Coba Lagi', onPressed: onRetry),
                TextButton(
                  onPressed: onSignOut,
                  child: const Text('Keluar dari akun'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
