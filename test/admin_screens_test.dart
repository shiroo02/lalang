import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../lib/features/admin/presentation/screens/admin_export_screen.dart';
import '../lib/features/admin/presentation/screens/admin_info_screen.dart';
import '../lib/features/admin/presentation/screens/admin_moderation_screen.dart';
import '../lib/features/admin/presentation/screens/admin_users_screen.dart';
import '../lib/features/admin/presentation/screens/admin_verification_screen.dart';
import 'admin_fixture.dart';

/// Semua layar admin tampil tanpa galat tata letak di HP sempit (360 px),
/// baik berisi data maupun kosong.
void main() {
  // Font tes bawaan (Ahem) jauh lebih lebar dari font asli; pakai Roboto dari
  // SDK Flutter agar luapan yang terdeteksi memang nyata.
  setUpAll(() async {
    final dir = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final f in ['Regular', 'Medium', 'Bold', 'Black']) {
      final bytes = File('$dir/Roboto-$f.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  final screens = <String, Widget>{
    'dashboard': AdminDashboardScreen(onSwitchTab: (_) {}),
    'verifikasi': const AdminVerificationScreen(),
    'pengguna': const AdminUsersScreen(),
    'moderasi': const AdminModerationScreen(),
    'informasi': const AdminInfoScreen(),
    'ekspor': const AdminExportScreen(),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final empty in [false, true]) {
      testWidgets('$name ${empty ? 'kosong' : 'berisi'}', (tester) async {
        // Tinggi besar agar seluruh isi ListView ikut dirender.
        tester.view.physicalSize = const Size(360, 5000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        AdminStore.instance = empty ? AdminStore() : fixtureStore();

        await tester.pumpWidget(MaterialApp(
          // Inter (font aplikasi) sedikit lebih lebar dari Roboto.
          home: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.1,
            maxScaleFactor: 1.1,
            child: Scaffold(body: screen),
          ),
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
