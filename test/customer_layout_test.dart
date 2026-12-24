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
import '../lib/features/customer/presentation/widgets/map_sheet_view.dart';
import '../lib/features/customer/presentation/widgets/umkm_map.dart';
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

  for (final MapEntry(key: name, value: (build, text)) in screens.entries) {
    testWidgets('$name memuat data dan muat di HP kecil dengan teks besar',
        (tester) async {
      await expectFitsSmallPhone(tester, build(), text);
    });
  }

  for (final (name, build, peek) in [
    ('Jelajahi', () => const CustomerShell(initialIndex: 1), 0.28),
    (
      'Hasil Scan',
      () => ScanResultsScreen(params: params, results: lapaks),
      0.35
    ),
  ]) {
    testWidgets('$name: panel ringkas, naik saat pin dipilih, turun lagi',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: build(),
      ));
      await settle();

      final view = find.byType(MapSheetView);
      final list = find.descendant(of: view, matching: find.byType(ListView));
      final detail =
          find.descendant(of: view, matching: find.text('Lihat detail'));
      UmkmMap map() => tester.widget<UmkmMap>(
          find.descendant(of: view, matching: find.byType(UmkmMap)));
      double sheet() =>
          tester.getSize(list).height / tester.getSize(view).height;

      expect(sheet(), closeTo(peek, 0.01));
      expect(detail, findsNothing);
      // Peta terlihat minimal separuh layar.
      expect(tester.getRect(list).top - tester.getRect(view).top,
          greaterThanOrEqualTo(400));

      map().markers.last.onTap!();
      await settle();
      expect(detail, findsOneWidget);
      expect(sheet(), closeTo(MapSheetView.focusFraction, 0.01));
      // Label (dan pin 60 px di bawahnya) tidak tertutup panel.
      final label = tester.getRect(find.descendant(
        of: find.byType(UmkmMap),
        matching: find.text(map().markers.last.label!),
      ));
      expect(label.bottom + 60, lessThan(tester.getRect(list).top));
      expect(label.top, greaterThan(tester.getRect(view).top));

      map().onTap!();
      await settle();
      expect(detail, findsNothing);
      expect(sheet(), closeTo(peek, 0.01));

      await tester.drag(list, const Offset(0, -500));
      await settle();
      expect(sheet(), greaterThan(0.8));

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
