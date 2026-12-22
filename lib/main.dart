import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app_gate.dart';
import 'app/app_navigator.dart';
import 'core/backend/backend.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/screens/reset_password_screen.dart';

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
        }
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
      home: const AppGate(),
    );
  }
}
