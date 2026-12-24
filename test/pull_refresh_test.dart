import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/session/session_store.dart';
import '../lib/core/theme/app_colors.dart';
import '../lib/core/widgets/pull_refresh.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/presentation/admin_shell.dart';
import '../lib/features/customer/data/discovery_store.dart';
import '../lib/features/customer/presentation/screens/customer_shell.dart';
import '../lib/features/customer/presentation/screens/notifications_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_shell.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await startFakeServer();
    await signInFakeCustomer();
    await signInFakeMitra();
  });

  /// Menunggu jawaban server tiruan dan animasi lingkaran.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto'),
      home: screen,
    ));
    await settle(tester);
  }

  /// Menarik dari hero, lalu mengembalikan permintaan yang dikirim.
  Future<List<String>> pull(WidgetTester tester) async {
    fakeRequests.clear();
    await tester.dragFrom(const Offset(8, 60), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    await settle(tester);
    expect(find.byType(RefreshProgressIndicator), findsNothing,
        reason: 'lingkaran harus berhenti');
    return [...fakeRequests];
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  final screens = <String, (Widget Function(), String)>{
    'Beranda': (() => const CustomerShell(), '/nearby_lapak'),
    'Tersimpan': (() => const CustomerShell(initialIndex: 2), '/favorites'),
    'Notifikasi': (() => const NotificationsScreen(), '/notifications'),
    'Home Mitra': (() => const MitraShell(), '/lapak'),
    'Lapak Saya': (() => const MitraShell(initialIndex: 1), '/lapak'),
    'Statistik': (
      () => const MitraShell(initialIndex: 2),
      '/lapak_daily_stats'
    ),
  };

  for (final MapEntry(key: name, value: (build, endpoint))
      in screens.entries) {
    testWidgets('$name: tarik ke bawah memuat ulang', (tester) async {
      await open(tester, build());
      expect((await pull(tester)).any((p) => p.endsWith(endpoint)), isTrue);
      await close(tester);
    });
  }

  for (final (index, title) in [
    (0, 'Dashboard'),
    (1, 'Verifikasi'),
    (3, 'Moderasi Konten'),
  ]) {
    testWidgets('Admin $title: tarik ke bawah memuat ulang', (tester) async {
      AdminStore.instance = AdminStore(loaded: true);
      SessionStore.instance.signIn(admin: true);
      addTearDown(SessionStore.instance.signIn);
      await open(tester, AdminShell(initialIndex: index));
      expect((await pull(tester)).any((p) => p.endsWith('/admin_dashboard')),
          isTrue);
      await close(tester);
    });
  }

  testWidgets('isi pendek tetap bisa ditarik; lingkaran biru di atas putih',
      (tester) async {
    var calls = 0;
    await open(
      tester,
      PullRefresh(
        onRefresh: () async => calls++,
        fill: const Center(child: Text('Kosong')),
        child: const SizedBox(height: 80),
      ),
    );
    await tester.dragFrom(const Offset(8, 60), const Offset(0, 400));
    await settle(tester);
    expect(calls, 1);
    final ring = tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    expect(ring.color, AppColors.primary);
    expect(ring.backgroundColor, Colors.white);
  });

  void resume(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets('dibuka lagi: hanya data lebih dari 60 detik yang dimuat ulang',
      (tester) async {
    var calls = 0;
    var age = const Duration(seconds: 30);
    await open(
      tester,
      PullRefresh(
        onRefresh: () async => calls++,
        loadedAt: () => DateTime.now().subtract(age),
        child: const SizedBox(height: 80),
      ),
    );
    resume(tester);
    expect(calls, 0);
    age = const Duration(seconds: 61);
    resume(tester);
    expect(calls, 1);
    await tester.pump();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets('segarkan diam-diam tidak menghapus isi Beranda', (tester) async {
    await open(tester, const CustomerShell());
    expect(DiscoveryStore.instance.status, FeedStatus.ready);
    final done = DiscoveryStore.instance.refresh(keepContent: true);
    expect(DiscoveryStore.instance.status, FeedStatus.ready);
    await tester.runAsync(() => done);
    expect(DiscoveryStore.instance.status, FeedStatus.ready);
    await close(tester);
  });
}
