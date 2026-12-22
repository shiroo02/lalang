import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import '../models/lapak_news.dart';

/// Kabar Lapak di Supabase (tabel `lapak_news` + foto di bucket `news-photos`).
class NewsRepository {
  NewsRepository._();

  static SupabaseClient get _c => Backend.client;
  static const String _bucket = 'news-photos';

  /// Menerbitkan kabar. Notifikasi ke pelanggan yang menyimpan lapak (dan tidak
  /// membisukannya) dibuat otomatis oleh trigger di database.
  /// [photos] sudah berupa JPEG di bawah 1 MB.
  static Future<LapakNews> publish({
    required String lapakId,
    required String lapakName,
    required String title,
    required String body,
    required List<Uint8List> photos,
  }) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }

    final inserted = await _c
        .from('lapak_news')
        .insert({'lapak_id': lapakId, 'title': title, 'body': body})
        .select('id, created_at')
        .single();
    final id = inserted['id'] as String;

    final uploaded = <String>[];
    try {
      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < photos.length; i++) {
        final path = '$uid/$id/${DateTime.now().microsecondsSinceEpoch}_$i.jpg';
        await _c.storage.from(_bucket).uploadBinary(
              path,
              photos[i],
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        uploaded.add(path);
        rows.add({'news_id': id, 'path': path, 'position': i});
      }
      if (rows.isNotEmpty) await _c.from('news_photos').insert(rows);
    } catch (_) {
      try {
        await _c.from('lapak_news').delete().eq('id', id);
      } catch (_) {}
      try {
        if (uploaded.isNotEmpty) await _c.storage.from(_bucket).remove(uploaded);
      } catch (_) {}
      rethrow;
    }

    return LapakNews(
      id: id,
      umkmId: lapakId,
      lapakName: lapakName,
      title: title,
      body: body,
      publishedAt: DateTime.parse(inserted['created_at'] as String).toLocal(),
      photoPaths: uploaded,
    );
  }

  /// Kabar terbaru satu lapak (yang tidak disembunyikan).
  static Future<List<LapakNews>> latestFor({
    required String lapakId,
    required String lapakName,
    int limit = 5,
  }) async {
    final rows = await _c
        .from('lapak_news')
        .select('id, title, body, created_at, photos:news_photos(path, position)')
        .eq('lapak_id', lapakId)
        .eq('hidden', false)
        .order('created_at', ascending: false)
        .limit(limit);

    return [
      for (final r in rows)
        LapakNews(
          id: r['id'] as String,
          umkmId: lapakId,
          lapakName: lapakName,
          title: r['title'] as String,
          body: r['body'] as String,
          publishedAt: DateTime.parse(r['created_at'] as String).toLocal(),
          photoPaths: _paths(r['photos']),
        ),
    ];
  }

  static List<String> _paths(Object? raw) {
    final list = [
      for (final e in (raw as List<dynamic>? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ]..sort((a, b) => ((a['position'] as num?) ?? 0)
        .compareTo((b['position'] as num?) ?? 0));
    return [for (final p in list) p['path'] as String];
  }
}
