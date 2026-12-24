import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_gate.dart';
import 'app/app_navigator.dart';
import 'core/backend/auth_service.dart';
import 'core/backend/backend.dart';
import 'core/config/app_links.dart';
import 'core/session/session_store.dart';
import 'core/theme/app_text.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/reset_password_screen.dart';
import 'features/customer/presentation/screens/shared_lapak_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Backend.init();
  runApp(const LalangApp());
}

class LalangApp extends StatefulWidget {
  const LalangApp({super.key});

  @override
  State<LalangApp> createState() => _LalangAppState();
}

class _LalangAppState extends State<LalangApp> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    if (Backend.isReady) {
      // Sesi berakhir dari server (mis. token kedaluwarsa) → kembali ke awal.
      _authSub = Backend.client.auth.onAuthStateChange.listen((state) {
        if (state.event == AuthChangeEvent.passwordRecovery) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            AppNavigator.navigatorKey.currentState?.push(MaterialPageRoute(
              builder: (_) => const ResetPasswordScreen(),
            ));
          });
        } else if (state.event == AuthChangeEvent.signedOut) {
          AppNavigator.handleRemoteSignOut();
        } else if (state.event == AuthChangeEvent.signedIn &&
            !SessionStore.instance.isLoggedIn &&
            !AuthService.isFormBusy) {
          // Email dikonfirmasi lewat tautan: AppGate membuka layar sesuai
          // peran dari server.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            AppNavigator.navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AppGate()),
              (_) => false,
            );
          });
        }
      }, onError: (Object e) {
        // Hanya tautan email yang gagal; galat lain (mis. penyegaran sesi saat
        // offline) tidak perlu mengganggu pengguna.
        final context = AppNavigator.navigatorKey.currentContext;
        if (context == null ||
            !context.mounted ||
            e is! AuthException ||
            !e.message.toLowerCase().contains('email link')) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AuthService.messageFor(e))),
        );
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lalang',
      debugShowCheckedModeBanner: false,
      navigatorKey: AppNavigator.navigatorKey,
      theme: AppTheme.light,
      // Kompromi: huruf HP yang sangat besar dibatasi agar tata letak utuh.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppText.maxScale,
        child: child!,
      ),
      home: const AppGate(),
      // Tautan bagikan dibuka di atas AppGate, jadi pemulihan sesi dan tombol
      // kembali tetap berjalan seperti biasa.
      onGenerateRoute: (settings) {
        final id = AppLinks.lapakIdFrom(settings.name);
        if (id == null) return null;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => SharedLapakScreen(lapakId: id),
        );
      },
    );
  }
}
