import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/config/app_links.dart';
import '../lib/features/mitra/data/lapak_store.dart';
import '../lib/features/mitra/models/lapak.dart';
import '../lib/features/mitra/presentation/screens/add_lapak_screen.dart';
import '../lib/features/mitra/presentation/screens/address_settings_screen.dart';
import '../lib/features/mitra/presentation/screens/create_news_screen.dart';
import '../lib/features/mitra/presentation/screens/live_gps_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_reviews_screen.dart';
import '../lib/features/mitra/presentation/screens/mitra_shell.dart';
import '../lib/features/mitra/presentation/widgets/business_type_sheet.dart';
import '../lib/features/mitra/presentation/widgets/lapak_picker.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(() async {
    await loadRoboto();
    await startFakeServer();
    await signInFakeMitra();
  });

  Lapak lapak(int i) => LapakStore.instance.items[i];

  final screens = <String, (Widget Function(), String)>{
    'Home Mitra': (() => const MitraShell(), 'Lokasi langsung'),
    'Lapak Saya': (
      () => const MitraShell(initialIndex: 1),
      'Slot lapak sudah penuh.'
    ),
    'Statistik': (
      () => const MitraShell(initialIndex: 2),
      'Lapak terpopuler'
    ),
    'Akun Mitra': (() => const MitraShell(initialIndex: 3), 'Keluar'),
    'Tambah lapak': (() => const AddLapakScreen(), 'Lapak akan ditinjau'),
    'Edit lapak ditolak': (
      () => AddLapakScreen(initial: lapak(1)),
      'Simpan & Ajukan Ulang'
    ),
    'Alamat bawaan': (() => const AddressSettingsScreen(), 'Alamat Bawaan'),
    'Ulasan lapak': (
      () => MitraReviewsScreen(lapak: lapak(0)),
      'ulasan sudah ditampilkan'
    ),
    'Buat kabar': (() => CreateNewsScreen(lapak: lapak(0)), 'Isi kabar'),
    'Buat kabar belum disetujui': (
      () => CreateNewsScreen(lapak: lapak(2)),
      'Kabar hanya bisa diterbitkan'
    ),
    'Live GPS': (
      () => const LiveGpsScreen(lapakName: 'Bakso Keliling'),
      'Bagikan Lokasi Real-time'
    ),
    'Jenis lapak': (
      () => const OpenOnStart(showBusinessTypeSheet),
      'Jasa / Pedagang Keliling'
    ),
    'Ganti lapak': (
      () => OpenOnStart((c) =>
          showLapakPicker(c, title: 'Ganti lapak', currentId: 'l1')),
      'Menunggu verifikasi'
    ),
  };

  for (final MapEntry(key: name, value: (build, text)) in screens.entries) {
    testWidgets('$name muat di HP kecil dengan teks besar', (tester) async {
      await expectFitsSmallPhone(tester, build(), text);
    });
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('Tambah Lapak ditolak saat sudah punya 3 lapak', (tester) async {
    await open(tester, const MitraShell(initialIndex: 1));
    await tester.tap(find.text('Tambah Lapak'));
    await tester.pump();
    expect(find.text('Maksimal 3 lapak per akun'), findsNWidgets(2));
    expect(find.text('Jenis lapak baru'), findsNothing);
    await close(tester);
  });

  testWidgets('Lapak yang masih menunggu tidak bisa dibuka', (tester) async {
    await open(tester, const MitraShell(initialIndex: 1));
    await tester.tap(find.byType(Switch).last);
    await tester.pump();
    expect(find.textContaining('Lapak masih ditinjau admin'), findsOneWidget);
    expect(lapak(2).isOpen, isFalse);
    await close(tester);
  });

  testWidgets('Hari libur menyembunyikan jamnya', (tester) async {
    await open(tester, const AddLapakScreen());
    expect(find.text('Libur'), findsOneWidget); // Minggu
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(find.text('Libur'), findsNWidgets(2));
    await close(tester);
  });

  testWidgets('Ulasan bisa berpindah lapak', (tester) async {
    await open(tester, MitraReviewsScreen(lapak: lapak(0)));
    await tester.tap(find.text(lapak(1).name));
    await tester.pump();
    // Subjudul hero dan pil terpilih.
    expect(find.text(lapak(1).name), findsNWidgets(2));
    await close(tester);
  });

  testWidgets('Bagikan membuka lembar sistem; bila tidak ada, tautan disalin',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      fakeShare.fails = false;
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    final l = lapak(0);
    final url = AppLinks.lapak(l.id);

    await open(tester, const MitraShell());
    await tester.tap(find.text('Bagikan'));
    await tester.pump();
    expect(fakeShare.shared.single.text,
        'Yuk mampir ke ${l.name} (${l.category}) di Lalang!\n$url');
    expect(copied, isNull);

    fakeShare.fails = true;
    await tester.tap(find.text('Bagikan'));
    await tester.pump();
    await tester.pump();
    expect(copied, url);
    expect(find.text('Tautan disalin'), findsOneWidget);
    await close(tester);
  });
}
