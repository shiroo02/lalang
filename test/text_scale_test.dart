import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/theme/app_text.dart';
import '../lib/core/widgets/button_pair.dart';
import '../lib/core/widgets/primary_button.dart';
import '../lib/core/widgets/secondary_button.dart';
import '../lib/main.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(loadRoboto);

  test('Ukuran huruf hanya dari AppText dan teks tidak dikecilkan paksa', () {
    // PDF memakai satuan kertas; logo dan avatar bagian dari gambar.
    const exempt = ['pdf_exporter.dart', 'lalang_brand.dart'];
    final wrong = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !exempt.any(f.path.endsWith) &&
            RegExp(r'FittedBox|fontSize: *\d').hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(wrong, isEmpty);
  });

  Future<(Rect, Rect)> pumpPair(WidgetTester tester, String confirm) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto'),
      home: Center(
        child: SizedBox(
          width: 264, // isi dialog di HP 360
          child: ButtonPair(
            labels: ['Batal', confirm],
            first: SecondaryButton(label: 'Batal', onPressed: () {}),
            second: PrimaryButton(label: confirm, onPressed: () {}),
          ),
        ),
      ),
    ));
    return (
      tester.getRect(find.byType(SecondaryButton)),
      tester.getRect(find.byType(PrimaryButton)),
    );
  }

  testWidgets('Dua tombol bertumpuk hanya bila teksnya panjang',
      (tester) async {
    var (cancel, confirm) = await pumpPair(tester, 'Hapus');
    expect(confirm.top, cancel.top);

    (cancel, confirm) = await pumpPair(tester, 'Ya, Pindahkan Status Buka');
    expect(confirm.bottom, lessThan(cancel.top)); // tombol utama di atas
    expect(confirm.width, 264);
  });

  testWidgets('Huruf HP yang sangat besar dibatasi', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const LalangApp());
    final context = tester.element(find.byType(Scaffold).first);
    expect(MediaQuery.textScalerOf(context).scale(100),
        moreOrLessEquals(100 * AppText.maxScale));
  });
}
