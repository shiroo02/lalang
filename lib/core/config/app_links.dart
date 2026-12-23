/// Tautan aplikasi untuk dibagikan.
class AppLinks {
  AppLinks._();

  /// Alamat versi web, tempat tautan bagikan dibuka.
  static const String baseUrl = String.fromEnvironment(
    'APP_BASE_URL',
    defaultValue: 'https://shiroo02.github.io/lalang/',
  );

  /// Tautan halaman satu lapak. Memakai `#` karena GitHub Pages tidak bisa
  /// mengarahkan jalur lain ke aplikasi.
  static String lapak(String id) =>
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/#/lapak/$id';

  static final RegExp _lapakPath = RegExp(
      r'^/lapak/([0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})/?$',
      caseSensitive: false);

  /// Id lapak dari nama rute `/lapak/<id>`, atau null bila bukan tautan lapak.
  static String? lapakIdFrom(String? route) =>
      _lapakPath.firstMatch(route ?? '')?[1];
}
