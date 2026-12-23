import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/customer/models/home_category.dart';
import '../lib/features/customer/models/scan_params.dart';
import '../lib/features/customer/models/umkm.dart';
import '../lib/features/customer/presentation/screens/category_list_screen.dart';
import '../lib/features/customer/presentation/screens/customer_search_screen.dart';
import '../lib/features/customer/presentation/screens/customer_shell.dart';
import '../lib/features/customer/presentation/screens/detail_lapak_screen.dart';
import '../lib/features/customer/presentation/screens/route_screen.dart';
import '../lib/features/customer/presentation/screens/scan_area_screen.dart';
import '../lib/features/customer/presentation/screens/scan_results_screen.dart';
import '../lib/features/customer/presentation/screens/scanning_animation_screen.dart';
import 'customer_fixture.dart';

void main() {
  late List<Umkm> lapaks;
  late ScanParams params;

  setUpAll(() async {
    await loadRoboto();
    (lapaks, params) = await startFakeServer();
  });

  final screens = <String, (Widget Function(), String)>{
    'Beranda': (() => const CustomerShell(), 'Kios Berkah'),
    'Jelajahi': (
      () => const CustomerShell(initialIndex: 1),
      '5 usaha di sekitarmu'
    ),
    'Detail Lapak': (
      () => DetailLapakScreen(umkm: lapaks[2]),
      'Rina Oktavia'
    ),
    'Scan Area': (() => const ScanAreaScreen(), 'Tambal Ban'),
    'Memindai': (
      () => ScanningAnimationScreen(params: params),
      'Memeriksa area'
    ),
    'Hasil Scan': (
      () => ScanResultsScreen(params: params, results: lapaks),
      '5 usaha ditemukan'
    ),
    'Hasil Scan kosong': (
      () => ScanResultsScreen(params: params, results: const []),
      'Perbesar Radius Scan'
    ),
    'Daftar kategori': (
      () => const CategoryListScreen(category: HomeCategory.toko),
      '2 usaha'
    ),
    'Pencarian': (
      () => const CustomerSearchScreen(),
      'Belum ada riwayat pencarian.'
    ),
    'Rute': (() => RouteScreen(umkm: lapaks[2]), 'Kembali ke hasil scan'),
  };

  // Galat overflow otomatis menggagalkan tes.
  for (final MapEntry(key: name, value: (build, text)) in screens.entries) {
    testWidgets('$name memuat data dan muat di HP kecil dengan teks besar',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: build(),
      ));
      for (var i = 0; i < 5; i++) {
        // Jawaban server tiruan diurai di isolate, jadi butuh waktu nyata.
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      final list = find.byWidgetPredicate((w) =>
          w is Scrollable && w.axisDirection == AxisDirection.down);
      final target = find.textContaining(text).hitTestable();
      var found = false;
      // Gulir sampai bawah agar seluruh isi ikut ditata.
      for (var i = 0; i < 20; i++) {
        found = found || target.evaluate().isNotEmpty;
        if (list.evaluate().isEmpty) break;
        await tester.drag(list.first, const Offset(0, -150),
            warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(found, isTrue, reason: '"$text" tidak tampil');

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
