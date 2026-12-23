import 'package:flutter_test/flutter_test.dart';

import '../lib/core/config/app_defaults.dart';

void main() {
  test('titik awal peta bawaan: Tapalang Barat', () {
    expect(AppDefaults.fallbackLat, -2.852855);
    expect(AppDefaults.fallbackLon, 118.803236);
    expect(AppDefaults.fallbackPlace, 'Tapalang Barat, Mamuju');
  });
}
