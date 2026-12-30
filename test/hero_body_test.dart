import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/config/app_defaults.dart';
import '../lib/core/theme/app_colors.dart';
import '../lib/core/widgets/hero_body.dart';
import '../lib/core/widgets/lalang_hero.dart';
import '../lib/features/auth/presentation/screens/welcome_screen.dart';
import 'customer_fixture.dart';

void main() {
  setUpAll(loadRoboto);

  testWidgets('area status bar tertutup hanya saat digulir', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 30);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: HeroBody(
          child: SingleChildScrollView(
            child: Column(children: [
              LalangHero(title: Text('Judul')),
              SizedBox(height: 2000),
            ]),
          ),
        ),
      ),
    ));
    final cover = find.byWidgetPredicate(
        (w) => w is ColoredBox && w.color == AppColors.primary);
    expect(cover, findsNothing);

    await tester.dragFrom(const Offset(20, 300), const Offset(0, -200));
    await tester.pump();
    expect(tester.getRect(cover), const Rect.fromLTWH(0, 0, 800, 30));

    await tester.dragFrom(const Offset(20, 300), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(cover, findsNothing);
  });

  for (final scale in [1.0, 1.15, 1.5, 2.0]) {
    testWidgets('chip lokasi utuh di 360 dp, huruf $scale', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Roboto'),
        home: const WelcomeScreen(),
      ));
      final text = find.text(AppDefaults.fallbackPlace);
      final paragraph = tester.renderObject<RenderParagraph>(find.descendant(
          of: text, matching: find.byType(RichText), matchRoot: true));
      expect(paragraph.maxLines, isNull);
      expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
      // Setiap huruf berada di dalam kotak teks dan layar.
      final boxes = paragraph.getBoxesForSelection(TextSelection(
          baseOffset: 0, extentOffset: AppDefaults.fallbackPlace.length));
      for (final b in boxes) {
        expect(b.right, lessThanOrEqualTo(paragraph.size.width + 0.5));
        expect(b.bottom, lessThanOrEqualTo(paragraph.size.height + 0.5));
      }
      expect(tester.getRect(text).right, lessThanOrEqualTo(360 - 24));
    });
  }
}
