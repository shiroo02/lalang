/// Tautan aplikasi untuk dibagikan.
class AppLinks {
  AppLinks._();

  /// TODO: ganti dengan domain / deep link Lalang yang sebenarnya.
  static const String baseUrl = 'https://lalang.id';

  /// Tautan halaman satu lapak.
  static String lapak(String id) => '$baseUrl/lapak/$id';
}
