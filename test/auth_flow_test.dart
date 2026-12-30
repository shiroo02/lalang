import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/widgets/lalang_hero.dart';
import '../lib/features/auth/presentation/screens/login_screen.dart';
import '../lib/features/auth/presentation/screens/register_screen.dart';
import '../lib/features/auth/presentation/screens/reset_password_screen.dart';
import '../lib/features/auth/presentation/screens/welcome_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_register_screen.dart';
import '../lib/features/support/presentation/screens/privacy_policy_screen.dart';
import '../lib/features/support/presentation/screens/terms_screen.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  // Animasi hero berulang terus: tanpa ini pumpAndSettle tidak pernah selesai.
  final dispatcher =
      TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
  setUp(() => dispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true));
  tearDown(dispatcher.clearAccessibilityFeaturesTestValue);

  testWidgets('animasi hero mengikuti animate dan pengaturan perangkat',
      (tester) async {
    Future<bool> runs({required bool animate, required bool disabled}) async {
      dispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: disabled);
      await tester.pumpWidget(MaterialApp(
        home: LalangHero(
            title: const Text('Uji'), showMap: true, animate: animate),
      ));
      await tester.pump(const Duration(seconds: 1));
      return tester.hasRunningAnimations;
    }

    expect(await runs(animate: true, disabled: false), isTrue);
    expect(await runs(animate: true, disabled: true), isFalse);
    expect(await runs(animate: true, disabled: false), isTrue);
    expect(await runs(animate: false, disabled: false), isFalse);
  });

  testWidgets('Masuk → Daftar sekarang → Pelanggan (pilihan bawaan)',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await _tap(tester, find.text('Daftar sekarang'));
    expect(find.text('Daftar sebagai'), findsOneWidget);
    await _tap(tester, find.text('Lanjutkan'));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(LoginScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('Daftar sebagai Penyedia membuka form mitra', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await _tap(tester, find.text('Daftar sekarang'));
    await _tap(tester, find.text('Penyedia UMKM/Jasa'));
    await _tap(tester, find.text('Lanjutkan'));
    expect(find.byType(MitraRegisterScreen), findsOneWidget);
  });

  testWidgets('tombol X menutup sheet tanpa berpindah layar', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await _tap(tester, find.text('Daftar sekarang'));
    await _tap(tester, find.byTooltip('Tutup'));
    expect(find.text('Daftar sebagai'), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('layar awal: Masuk membuka login, Daftar membuka sheet',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    await _tap(tester, find.text('Daftar'));
    expect(find.text('Daftar sebagai'), findsOneWidget);
    await _tap(tester, find.byTooltip('Tutup'));
    await _tap(tester, find.text('Masuk'));
    expect(find.byType(LoginScreen), findsOneWidget);
    await _tap(tester, find.byTooltip('Kembali'));
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('sheet lupa kata sandi memvalidasi email', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await _tap(tester, find.text('Lupa kata sandi?'));
    await _tap(tester, find.text('Kirim Tautan Reset'));
    expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
  });

  // Tanpa Supabase, panggilan server selalu gagal dan memunculkan SnackBar:
  // ada SnackBar = form lolos dan server dipanggil.
  for (final (screen, button, values) in const [
    (
      RegisterScreen(),
      'Daftar Sekarang',
      ['Budi', 'budi@contoh.com', 'rahasia123', 'rahasia123'],
    ),
    (
      MitraRegisterScreen(),
      'Lanjutkan Pendaftaran',
      [
        'Budi',
        'budi@contoh.com',
        '081234567890',
        'rahasia123',
        'rahasia123',
      ],
    ),
  ]) {
    testWidgets('${screen.runtimeType} wajib mencentang persetujuan',
        (tester) async {
      const error =
          'Setujui Ketentuan Layanan dan Kebijakan Privasi untuk mendaftar';
      await tester.pumpWidget(MaterialApp(home: screen));
      for (final (i, value) in values.indexed) {
        await tester.enterText(find.byType(TextFormField).at(i), value);
      }

      await _tap(tester, find.text(button));
      expect(find.text(error), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await _tap(tester, find.byType(Checkbox));
      expect(find.text(error), findsNothing);
      await _tap(tester, find.text(button));
      expect(find.byType(SnackBar), findsOneWidget);
    });
  }

  testWidgets('tautan di centang membuka Ketentuan dan Privasi',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    await _tap(tester, find.text('Ketentuan Layanan'));
    expect(find.byType(TermsScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Kebijakan Privasi'));
    expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
  });

  // Galat overflow otomatis menggagalkan tes.
  for (final screen in const [
    WelcomeScreen(),
    LoginScreen(),
    RegisterScreen(),
    MitraRegisterScreen(),
    ResetPasswordScreen(),
  ]) {
    testWidgets('${screen.runtimeType} muat di HP kecil dengan teks besar',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(home: screen));
      expect(tester.takeException(), isNull);
    });
  }
}
