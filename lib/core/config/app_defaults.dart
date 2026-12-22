/// Titik pusat cadangan (dipakai jika GPS/lokasi pengguna belum tersedia dan
/// untuk tombol "Pakai titik contoh"). Atur lewat env.json agar sesuai
/// wilayah layananmu, mis. pusat Kecamatan Tapalang Barat:
///   "DEFAULT_LAT": "-2.xxxx", "DEFAULT_LON": "118.xxxx", "DEFAULT_PLACE": "Tapalang Barat"
///
/// Catatan: Dart tidak punya `double.fromEnvironment`, jadi nilainya dibaca
/// sebagai teks lalu diubah menjadi angka. Karena itu koordinat ini BUKAN
/// konstanta kompilasi — jangan dipakai di dalam `const`.
class AppDefaults {
  AppDefaults._();

  static const String _latText =
      String.fromEnvironment('DEFAULT_LAT', defaultValue: '-6.8915');
  static const String _lonText =
      String.fromEnvironment('DEFAULT_LON', defaultValue: '107.6107');

  static final double fallbackLat = double.tryParse(_latText) ?? -6.8915;
  static final double fallbackLon = double.tryParse(_lonText) ?? 107.6107;

  static const String fallbackPlace =
      String.fromEnvironment('DEFAULT_PLACE', defaultValue: 'Coblong, Bandung');
}
