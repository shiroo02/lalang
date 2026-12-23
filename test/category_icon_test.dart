import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/customer/models/business_category.dart';
import '../lib/features/customer/presentation/widgets/category_icon.dart';

void main() {
  BusinessCategory kopi(String? url) => BusinessCategory.fromDb(
      id: 'k', name: 'Kopi', group: 'umkm', iconUrl: url);

  testWidgets('ikon bawaan dipakai tanpa unggahan atau bila gagal dimuat',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: CategoryIcon(kopi(null))));
    expect(find.byIcon(Icons.coffee_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    // Permintaan jaringan selalu gagal (400) di dalam tes.
    await tester.pumpWidget(
        MaterialApp(home: CategoryIcon(kopi('https://contoh.id/a.png'))));
    expect(find.byType(Image), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.coffee_outlined), findsOneWidget);
  });
}
