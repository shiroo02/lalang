import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/widgets/primary_button.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/presentation/widgets/admin_widgets.dart';
import '../lib/features/mitra/data/lapak_store.dart';
import '../lib/features/mitra/presentation/screens/mitra_shell.dart';
import '../lib/features/mitra/presentation/widgets/no_lapak_card.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(() async {
    await startFakeServer();
    await signInFakeMitra();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  for (final (tab, name) in ['Home', 'Lapak Saya'].indexed) {
    testWidgets('$name: memuat, lalu daftar kosong menampilkan Tambah Lapak',
        (tester) async {
      fakeMitraEmpty = true;
      final hold = fakeHold = Completer<void>();
      addTearDown(() {
        fakeMitraEmpty = false;
        fakeHold = null;
      });
      LapakStore.instance.reset();
      LapakStore.instance.load();
      await tester.pumpWidget(MaterialApp(home: MitraShell(initialIndex: tab)));

      Finder inCard(Finder f) =>
          find.descendant(of: find.byType(NoLapakCard), matching: f);
      expect(inCard(find.byType(CircularProgressIndicator)), findsOneWidget);

      hold.complete();
      await settle(tester);
      expect(inCard(find.byType(CircularProgressIndicator)), findsNothing);
      expect(inCard(find.widgetWithText(PrimaryButton, 'Tambah Lapak')),
          findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }

  testWidgets('AdminLoadError mengikuti galat terbaru', (tester) async {
    fakeDataFails = true;
    addTearDown(() {
      fakeDataFails = false;
      AdminStore.instance.reset();
    });
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: AdminLoadError())));
    expect(find.text('gagal'), findsNothing);
    AdminStore.instance.load();
    await settle(tester);
    expect(find.text('gagal'), findsOneWidget);
  });
}
