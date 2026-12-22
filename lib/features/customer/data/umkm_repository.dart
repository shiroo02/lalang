import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import '../../../core/lbs/haversine.dart';
import '../models/umkm.dart';
import 'category_store.dart';
import 'umkm_mapper.dart';

/// Mencari & membaca lapak untuk pelanggan (hanya lapak yang disetujui —
/// ditegakkan oleh RLS di server).
class UmkmRepository {
  UmkmRepository._();

  static SupabaseClient get _c => Backend.client;

  static const String _detailSelect =
      '*, category:categories(id, name, grp), '
      'hours:lapak_hours(day, active, open_time, close_time), '
      'photos:lapak_photos(path, position)';

  static List<Map<String, dynamic>> _rows(Object? raw) => [
        for (final e in (raw as List<dynamic>? ?? const []))
          Map<String, dynamic>.from(e as Map),
      ];

  /// Lapak terdekat (diurutkan dari yang paling dekat). Radius dibatasi di
  /// server: tamu maks. 1 km, pengguna login maks. 10 km.
  static Future<List<Umkm>> nearby({
    required double lat,
    required double lon,
    required int radiusM,
    bool onlyOpen = false,
  }) async {
    await CategoryStore.instance.load();
    final raw = await _c.rpc('nearby_lapak', params: {
      'p_lat': lat,
      'p_lon': lon,
      'p_radius_m': radiusM,
      'p_only_open': onlyOpen,
    });
    return [
      for (final r in _rows(raw))
        UmkmMapper.fromNearbyRow(
          r,
          category: CategoryStore.instance.resolve(
            id: r['category_id'] as String?,
            name: r['category_name'] as String?,
            group: r['grp'] as String?,
          ),
        ),
    ];
  }

  static double? _distance(
    Map<String, dynamic> row,
    double? lat,
    double? lon,
  ) {
    if (lat == null || lon == null) return null;
    final plat = (row['lat'] as num?)?.toDouble();
    final plon = (row['lon'] as num?)?.toDouble();
    if (plat == null || plon == null) return null;
    return calculateHaversineDistance(lat, lon, plat, plon) * 1000;
  }

  /// Detail lengkap satu lapak (jam buka, semua foto, rating).
  static Future<Umkm?> byId(String id, {double? lat, double? lon}) async {
    await CategoryStore.instance.load();
    final row = await _c
        .from('lapak')
        .select(_detailSelect)
        .eq('id', id)
        .eq('status', 'approved')
        .maybeSingle();
    if (row == null) return null;

    final rating = await _c
        .from('lapak_ratings')
        .select('avg_rating, review_count')
        .eq('lapak_id', id)
        .maybeSingle();

    final cat = row['category'] as Map<String, dynamic>?;
    return UmkmMapper.fromLapakRow(
      row,
      category: CategoryStore.instance.resolve(
        id: row['category_id'] as String?,
        name: cat?['name'] as String?,
        group: cat?['grp'] as String?,
      ),
      rating: rating,
      distanceMeters: _distance(row, lat, lon),
    );
  }

  /// Beberapa lapak sekaligus (untuk Tersimpan), mengikuti urutan [ids].
  static Future<List<Umkm>> byIds(
    List<String> ids, {
    double? lat,
    double? lon,
  }) async {
    if (ids.isEmpty) return const [];
    await CategoryStore.instance.load();

    final rows = _rows(await _c
        .from('lapak')
        .select(_detailSelect)
        .inFilter('id', ids)
        .eq('status', 'approved'));
    final ratings = {
      for (final r in _rows(await _c
          .from('lapak_ratings')
          .select('lapak_id, avg_rating, review_count')
          .inFilter('lapak_id', ids)))
        r['lapak_id'] as String: r,
    };

    final byId = <String, Umkm>{};
    for (final row in rows) {
      final cat = row['category'] as Map<String, dynamic>?;
      final id = row['id'] as String;
      byId[id] = UmkmMapper.fromLapakRow(
        row,
        category: CategoryStore.instance.resolve(
          id: row['category_id'] as String?,
          name: cat?['name'] as String?,
          group: cat?['grp'] as String?,
        ),
        rating: ratings[id],
        distanceMeters: _distance(row, lat, lon),
      );
    }
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  // ----------------------------------------------------------- favorit ----

  static String get _uid {
    final id = _c.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }
    return id;
  }

  /// Id lapak favorit, yang terbaru disimpan di urutan pertama.
  static Future<List<String>> favoriteIds() async {
    final rows = _rows(await _c
        .from('favorites')
        .select('lapak_id')
        .eq('user_id', _uid)
        .order('created_at', ascending: false));
    return [for (final r in rows) r['lapak_id'] as String];
  }

  static Future<void> addFavorite(String lapakId) async {
    await _c.from('favorites').insert({'user_id': _uid, 'lapak_id': lapakId});
  }

  static Future<void> removeFavorite(String lapakId) async {
    await _c
        .from('favorites')
        .delete()
        .eq('user_id', _uid)
        .eq('lapak_id', lapakId);
  }

  // ---------------------------------------------------------- statistik ----

  /// Mencatat dilihat ('view'), klik rute ('route'), atau klik WA ('wa').
  /// Gagal dicatat tidak mengganggu pengguna.
  static Future<void> track(String lapakId, String kind) async {
    try {
      await _c.rpc('track_lapak_event',
          params: {'p_lapak': lapakId, 'p_kind': kind});
    } catch (_) {}
  }
}
