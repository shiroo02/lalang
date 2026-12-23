import 'package:flutter/widgets.dart';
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

  for (final MapEntry(key: name, value: (build, text)) in screens.entries) {
    testWidgets('$name memuat data dan muat di HP kecil dengan teks besar',
        (tester) async {
      await expectFitsSmallPhone(tester, build(), text);
    });
  }
}
