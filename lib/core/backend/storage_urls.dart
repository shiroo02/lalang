import 'backend.dart';

/// Alamat publik foto di Supabase Storage (bucket bersifat publik).
class StorageUrls {
  StorageUrls._();

  static String lapakPhoto(String path) =>
      Backend.client.storage.from('lapak-photos').getPublicUrl(path);

  static String newsPhoto(String path) =>
      Backend.client.storage.from('news-photos').getPublicUrl(path);

  static String? categoryIcon(String? path) => path == null
      ? null
      : Backend.client.storage.from('category-icons').getPublicUrl(path);
}
