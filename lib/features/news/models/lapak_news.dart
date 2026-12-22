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

  /// Baris `lapak_news` beserta relasi `lapak(name)` dan `photos`.
  factory LapakNews.fromRow(Map<String, dynamic> r) => LapakNews(
        id: r['id'] as String,
        umkmId: r['lapak_id'] as String,
        lapakName: (r['lapak'] as Map)['name'] as String,
        title: r['title'] as String,
        body: r['body'] as String,
        publishedAt: DateTime.parse(r['created_at'] as String).toLocal(),
        photoPaths: pathsFrom(r['photos']),
      );

  /// Path foto dari relasi `news_photos`, sesuai urutan posisi.
  static List<String> pathsFrom(Object? raw) {
    final list = [
      for (final e in (raw as List<dynamic>? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ]..sort((a, b) => ((a['position'] as num?) ?? 0)
        .compareTo((b['position'] as num?) ?? 0));
    return [for (final p in list) p['path'] as String];
  }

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
