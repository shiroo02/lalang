/// Titik awal peta sebelum GPS/lokasi pengguna tersedia (Kecamatan Tapalang
/// Barat). Untuk wilayah lain, atur DEFAULT_LAT, DEFAULT_LON, dan DEFAULT_PLACE
/// lewat env.json.
///
/// Catatan: Dart tidak punya `double.fromEnvironment`, jadi nilainya dibaca
/// sebagai teks lalu diubah menjadi angka. Karena itu koordinat ini BUKAN
/// konstanta kompilasi — jangan dipakai di dalam `const`.
class AppDefaults {
  AppDefaults._();

  static const String _latText =
      String.fromEnvironment('DEFAULT_LAT', defaultValue: '-2.852855');
  static const String _lonText =
      String.fromEnvironment('DEFAULT_LON', defaultValue: '118.803236');

  static final double fallbackLat = double.tryParse(_latText) ?? -2.852855;
  static final double fallbackLon = double.tryParse(_lonText) ?? 118.803236;

  static const String fallbackPlace =
      String.fromEnvironment('DEFAULT_PLACE', defaultValue: 'Tapalang Barat, Mamuju');
}
