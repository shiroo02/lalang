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

  static const String _select = 'id, lapak_id, title, body, created_at, '
      'lapak(name), photos:news_photos(path, position)';

  /// Kabar terbaru satu lapak (yang tidak disembunyikan).
  static Future<List<LapakNews>> latestFor(String lapakId,
      {int limit = 5}) async {
    final rows = await _c
        .from('lapak_news')
        .select(_select)
        .eq('lapak_id', lapakId)
        .eq('hidden', false)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(LapakNews.fromRow).toList();
  }

  /// `null` jika kabar sudah dihapus atau disembunyikan.
  static Future<LapakNews?> byId(String id) async {
    final row = await _c
        .from('lapak_news')
        .select(_select)
        .eq('id', id)
        .eq('hidden', false)
        .maybeSingle();
    return row == null ? null : LapakNews.fromRow(row);
  }

  /// Lapak yang kabarnya dibisukan akun ini (dibatasi RLS).
  static Future<Set<String>> mutedLapakIds() async {
    final rows = await _c.from('news_mutes').select('lapak_id');
    return {for (final r in rows) r['lapak_id'] as String};
  }

  static Future<void> setMuted(String lapakId, bool muted) async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }
    if (!muted) {
      await _c
          .from('news_mutes')
          .delete()
          .eq('user_id', uid)
          .eq('lapak_id', lapakId);
      return;
    }
    try {
      await _c
          .from('news_mutes')
          .insert({'user_id': uid, 'lapak_id': lapakId});
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow; // sudah dibisukan sebelumnya
    }
  }
}
