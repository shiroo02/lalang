import 'dart:typed_data';

/// Kabar yang diterbitkan Mitra untuk pelanggan (stok baru, promo, dll.).
class LapakNews {
  const LapakNews({
    required this.id,
    required this.umkmId,
    required this.lapakName,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.photos = const [],
    this.photoAssets = const [],
    this.photoPaths = const [],
  });

  final String id;

  /// Id usaha di sisi pelanggan (dipakai untuk favorit & bisukan).
  final String umkmId;
  final String lapakName;
  final String title;
  final String body;
  final DateTime publishedAt;

  /// Foto hasil unggah Mitra.
  final List<Uint8List> photos;

  /// Foto bawaan (data contoh).
  final List<String> photoAssets;

  /// Path foto di Supabase Storage (kabar yang sudah diterbitkan).
  final List<String> photoPaths;

  int get photoCount {
    if (photos.isNotEmpty) return photos.length;
    if (photoPaths.isNotEmpty) return photoPaths.length;
    return photoAssets.length;
  }
}
