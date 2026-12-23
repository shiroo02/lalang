import 'package:flutter_test/flutter_test.dart';

import '../lib/core/config/app_links.dart';
import '../lib/features/customer/presentation/screens/shared_lapak_screen.dart';
import '../lib/main.dart';

void main() {
  const id = '3f2b8c1e-1111-4222-8333-0123456789ab';

  test('tautan bagikan dan pembacaannya cocok', () {
    expect(AppLinks.lapak(id),
        'https://shiroo02.github.io/lalang/#/lapak/$id');
    expect(AppLinks.lapakIdFrom(Uri.parse(AppLinks.lapak(id)).fragment), id);
    for (final r in [null, '/', '/lapak', '/lapak/abc', '/admin/$id']) {
      expect(AppLinks.lapakIdFrom(r), isNull, reason: '$r');
    }
  });

  testWidgets('membuka aplikasi dari tautan: lapak, lalu kembali ke aplikasi',
      (tester) async {
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/lapak/$id';
    addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
    await tester.pumpWidget(const LalangApp());
    await tester.pumpAndSettle();
    expect(find.byType(SharedLapakScreen), findsOneWidget);

    // Tanpa Supabase, pemuatan gagal: harus ada jalan masuk ke aplikasi.
    await tester.tap(find.text('Buka Lalang'));
    await tester.pumpAndSettle();
    expect(find.byType(SharedLapakScreen), findsNothing);
    expect(find.text('Server belum dikonfigurasi'), findsOneWidget);
  });
}
