import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/widgets/app_bottom_nav.dart';
import '../lib/features/customer/presentation/screens/customer_search_screen.dart';
import '../lib/features/customer/presentation/screens/customer_shell.dart';

void main() {
  /// Menghabiskan timer peta dan GPS sebelum tes selesai.
  Future<void> drain(WidgetTester tester) =>
      tester.pump(const Duration(minutes: 1));

  /// Label tab yang ditandai aktif (juga yang dibacakan pembaca layar).
  List<String> selectedTabs(WidgetTester tester) => [
        for (final label in ['Home', 'Jelajahi', 'Tersimpan', 'Akun'])
          if (tester
              .getSemantics(find.descendant(
                of: find.byType(AppBottomNav),
                matching: find.text(label),
              ))
              .flagsCollection
              .isSelected
              .toBoolOrNull() ??
              false)
            label,
      ];

  testWidgets('navigasi bawah: tiap tab berpindah dan hanya satu yang aktif',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CustomerShell()));
    await tester.pump();
    expect(selectedTabs(tester), ['Home']);

    for (final (i, label) in ['Home', 'Jelajahi', 'Tersimpan', 'Akun'].indexed) {
      await tester.tap(find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.text(label),
      ));
      await tester.pump();
      expect(selectedTabs(tester), [label]);
      final stack = tester.widget<IndexedStack>(find.byType(IndexedStack).first);
      expect(stack.index, i);
    }
    await drain(tester);
  });

  testWidgets('kolom cari di Beranda bisa diketuk di bagian yang menimpa hero',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CustomerShell()));
    await tester.pump();
    final hint = find.text('Cari toko, jajanan, atau jasa...').first;
    await tester.tapAt(tester.getTopLeft(hint) + const Offset(10, -4));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CustomerSearchScreen), findsOneWidget);
    await drain(tester);
  });
}
