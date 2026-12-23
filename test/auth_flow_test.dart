import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/auth/presentation/screens/login_screen.dart';
import '../lib/features/auth/presentation/screens/register_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_register_screen.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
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
}
