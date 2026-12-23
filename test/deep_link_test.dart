import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/core/backend/auth_service.dart';

void main() {
  test('skema tautan email terdaftar di Android dan iOS', () {
    final uri = Uri.parse(AuthService.mobileRedirect);
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest,
        contains('android:scheme="${uri.scheme}" android:host="${uri.host}"'));
    expect(File('ios/Runner/Info.plist').readAsStringSync(),
        contains('<string>${uri.scheme}</string>'));
  });
}
