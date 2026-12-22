import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/backend/auth_service.dart';
import '../../../core/backend/backend.dart';
import '../models/day_schedule.dart';
import '../models/lapak.dart';
import '../models/lapak_stats.dart';
import 'lapak_mapper.dart';

/// Data isian form Tambah/Edit Lapak.
class LapakInput {
  const LapakInput({
    required this.name,
    required this.categoryId,
    required this.type,
    required this.description,
    required this.whatsapp,
    required this.lat,
    required this.lon,
    required this.schedule,
    required this.slots,
    this.priceMin,
    this.priceMax,
  });

  final String name;
  final String? categoryId;
  final LapakType type;
  final String description;
  final String whatsapp;
  final int? priceMin;
  final int? priceMax;
  final double lat;
  final double lon;
  final List<DaySchedule> schedule;

  /// Foto berurutan: `String` = path yang sudah tersimpan, `Uint8List` = foto
  /// baru yang akan diunggah.
  final List<Object> slots;
}

/// Semua akses data lapak milik Mitra ke Supabase (RLS memastikan hanya milik
/// sendiri yang bisa diubah).
class LapakRepository {
  LapakRepository._();

  static SupabaseClient get _c => Backend.client;

  static const String _bucket = 'lapak-photos';
  static const String _select =
      '*, category:categories(id, name), '
      'hours:lapak_hours(day, active, open_time, close_time), '
      'photos:lapak_photos(path, position)';

  static String get _uid {
    final id = _c.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure('Sesi berakhir. Silakan masuk ulang.');
    }
    return id;
  }

  // -------------------------------------------------------------- baca ----

  static Future<List<Lapak>> fetchMine() async {
    final rows = await _c
        .from('lapak')
        .select(_select)
        .eq('owner_id', _uid)
        .order('created_at');

    final ids = [for (final r in rows) r['id'] as String];
    final totals = await _weekTotals(ids);
    return [
      for (final r in rows)
        LapakMapper.fromRow(r, totals: totals[r['id']] ?? WeekTotals.zero),
    ];
  }

  static Future<Lapak> fetchOne(String id) async {
    final row = await _c.from('lapak').select(_select).eq('id', id).single();
    final totals = await _weekTotals([id]);
    return LapakMapper.fromRow(row, totals: totals[id] ?? WeekTotals.zero);
  }

  static Future<Map<String, WeekTotals>> _weekTotals(List<String> ids) async {
    if (ids.isEmpty) return {};
    final from = LapakMapper.dayKey(
      LapakMapper.witaToday().subtract(const Duration(days: 6)),
    );
    final rows = await _c
        .from('lapak_daily_stats')
        .select('lapak_id, views, route_clicks, wa_clicks')
        .inFilter('lapak_id', ids)
        .gte('day', from);
    return LapakMapper.weekTotals(rows);
  }

  /// Statistik 30 hari terakhir untuk grafik.
  static Future<LapakStats> fetchStats(String lapakId) async {
    final from = LapakMapper.dayKey(
      LapakMapper.witaToday().subtract(const Duration(days: 29)),
    );
    final rows = await _c
        .from('lapak_daily_stats')
        .select('day, views, route_clicks, wa_clicks')
        .eq('lapak_id', lapakId)
        .gte('day', from);
    return LapakMapper.statsFrom(rows);
  }

  // ------------------------------------------------------------- tulis ----

  static Future<Lapak> create(LapakInput input) async {
    final uid = _uid;
    final inserted = await _c
        .from('lapak')
        .insert({
          'owner_id': uid,
          'category_id': input.categoryId,
          'name': input.name,
          'type': input.type == LapakType.roaming ? 'roaming' : 'fixed',
          'description': input.description,
          'whatsapp': input.whatsapp,
          'price_min': input.priceMin,
          'price_max': input.priceMax,
          'lat': input.lat,
          'lon': input.lon,
        })
        .select('id')
        .single();
    final id = inserted['id'] as String;

    final uploaded = <String>[];
    try {
      await _c
          .from('lapak_hours')
          .insert(LapakMapper.hoursRows(id, input.schedule));

      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < input.slots.length; i++) {
        final slot = input.slots[i];
        if (slot is Uint8List) {
          final path = await _upload(uid, id, slot, i);
          uploaded.add(path);
          rows.add({'lapak_id': id, 'path': path, 'position': i});
        }
      }
      if (rows.isNotEmpty) await _c.from('lapak_photos').insert(rows);
    } catch (_) {
      // Gagal di tengah jalan: batalkan agar tidak ada lapak setengah jadi.
      try {
        await _c.from('lapak').delete().eq('id', id);
      } catch (_) {}
      await _removeFiles(uploaded);
      rethrow;
    }

    return fetchOne(id);
  }

  static Future<Lapak> update(Lapak current, LapakInput input) async {
    final uid = _uid;
    final id = current.id;

    await _c.from('lapak').update({
      'category_id': input.categoryId,
      'name': input.name,
      'description': input.description,
      'whatsapp': input.whatsapp,
      'price_min': input.priceMin,
      'price_max': input.priceMax,
      'lat': input.lat,
      'lon': input.lon,
    }).eq('id', id);

    await _c.from('lapak_hours').delete().eq('lapak_id', id);
    await _c
        .from('lapak_hours')
        .insert(LapakMapper.hoursRows(id, input.schedule));

    // Foto: hapus yang dibuang, unggah yang baru, atur ulang urutan.
    final kept = [
      for (final s in input.slots)
        if (s is String) s,
    ];
    final removed =
        current.photoPaths.where((p) => !kept.contains(p)).toList();
    if (removed.isNotEmpty) {
      await _c
          .from('lapak_photos')
          .delete()
          .eq('lapak_id', id)
          .inFilter('path', removed);
    }

    final uploaded = <String>[];
    try {
      final rows = <Map<String, dynamic>>[];
      for (var i = 0; i < input.slots.length; i++) {
        final slot = input.slots[i];
        if (slot is Uint8List) {
          final path = await _upload(uid, id, slot, i);
          uploaded.add(path);
          rows.add({'lapak_id': id, 'path': path, 'position': i});
        }
      }
      if (rows.isNotEmpty) await _c.from('lapak_photos').insert(rows);
    } catch (_) {
      await _removeFiles(uploaded);
      rethrow;
    }

    for (var i = 0; i < input.slots.length; i++) {
      final slot = input.slots[i];
      if (slot is String) {
        await _c
            .from('lapak_photos')
            .update({'position': i})
            .eq('lapak_id', id)
            .eq('path', slot);
      }
    }
    await _removeFiles(removed);

    // Lapak yang ditolak dan sudah diperbaiki → ajukan ulang.
    if (current.status == LapakStatus.rejected) {
      await _c.rpc('resubmit_lapak', params: {'p_lapak': id});
    }

    return fetchOne(id);
  }

  static Future<void> delete(Lapak lapak) async {
    await _c.from('lapak').delete().eq('id', lapak.id);
    await _removeFiles(lapak.photoPaths);
  }

  static Future<void> setOpen(String id, bool open) async {
    await _c.rpc('set_lapak_open', params: {'p_lapak': id, 'p_open': open});
  }

  static Future<void> updateFixedLocation(
    String id,
    double lat,
    double lon,
  ) async {
    await _c.from('lapak').update({'lat': lat, 'lon': lon}).eq('id', id);
  }

  static Future<void> pushLiveLocation(
    String id,
    double lat,
    double lon,
  ) async {
    await _c.rpc(
      'update_live_location',
      params: {'p_lapak': id, 'p_lat': lat, 'p_lon': lon},
    );
  }

  // ------------------------------------------------------------ Storage ----

  /// [bytes] sudah berupa JPEG di bawah 1 MB (lihat PhotoCompressor).
  static Future<String> _upload(
    String uid,
    String lapakId,
    Uint8List bytes,
    int index,
  ) async {
    final path =
        '$uid/$lapakId/${DateTime.now().microsecondsSinceEpoch}_$index.jpg';
    await _c.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    return path;
  }

  static Future<void> _removeFiles(List<String> paths) async {
    if (paths.isEmpty) return;
    try {
      await _c.storage.from(_bucket).remove(paths);
    } catch (_) {
      // Berkas yatim tidak mengganggu pengguna; dibersihkan belakangan.
    }
  }
}
