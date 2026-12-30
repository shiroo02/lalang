import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../lib/core/session/profile_store.dart';
import '../lib/core/session/session_store.dart';
import '../lib/features/auth/presentation/screens/welcome_screen.dart';
import '../lib/features/customer/presentation/screens/customer_account_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_account_screen.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await startFakeServer();
  });
  setUp(() async {
    fakeDataFails = fakeStorageFails = false;
    fakeRestricted = fakeDeleteFails = false;
    await signInFakeMitra();
    fakeRequests.clear();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    await tap(tester, 'Hapus Akun');
  }

  Iterable<String> deletions() => fakeRequests
      .where((p) => p.contains('/storage/') || p.contains('delete_own'));

  testWidgets('batal di konfirmasi kedua: tidak ada yang dihapus',
      (tester) async {
    await open(tester, const CustomerAccountScreen());
    await tap(tester, 'Lanjutkan');
    await tap(tester, 'Batal');
    expect(deletions(), isEmpty);
    expect(SessionStore.instance.isLoggedIn, isTrue);
  });

  testWidgets('berhasil: foto dulu, lalu akun, lalu layar awal',
      (tester) async {
    await open(tester, const CustomerAccountScreen());
    await tap(tester, 'Lanjutkan');
    await tap(tester, 'Hapus Permanen');
    expect(deletions().first, contains('/storage/'));
    expect(deletions().last, endsWith('/rpc/delete_own_account'));
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(SessionStore.instance.isLoggedIn, isFalse);
    expect(ProfileStore.instance.id, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  // Tahap yang gagal, pesannya, dan sejauh mana penghapusan sempat berjalan.
  for (final (name, fail, message, storage, rpc) in [
    (
      'akun dibatasi',
      () => fakeRestricted = true,
      'Akun belum terhapus. Akunmu sedang dibatasi. Hubungi admin.',
      false,
      false
    ),
    (
      'status gagal dicek',
      () => fakeDataFails = true,
      'Akun belum terhapus. gagal',
      false,
      false
    ),
    (
      'foto gagal',
      () => fakeStorageFails = true,
      'Akun belum terhapus. Terjadi kesalahan. Coba lagi. '
          'Sebagian foto mungkin sudah terhapus.',
      true,
      false
    ),
    (
      'akun gagal',
      () => fakeDeleteFails = true,
      'Akun belum terhapus. gagal Sebagian foto mungkin sudah terhapus.',
      true,
      true
    ),
  ]) {
    testWidgets('$name: pesan, akun tetap masuk', (tester) async {
      await open(tester, const MitraAccountScreen());
      await tap(tester, 'Lanjutkan');
      fail(); // sesudah masuk: hanya server yang tahu
      await tap(tester, 'Hapus Permanen');
      expect(find.text(message), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(deletions().any((p) => p.contains('/storage/')), storage);
      expect(deletions().any((p) => p.contains('delete_own')), rpc);
      expect(find.byType(MitraAccountScreen), findsOneWidget);
      expect(SessionStore.instance.isLoggedIn, isTrue);
      expect(Supabase.instance.client.auth.currentSession, isNotNull);
    });
  }
}
