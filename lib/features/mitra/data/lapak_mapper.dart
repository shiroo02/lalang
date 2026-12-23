import 'package:flutter/material.dart' show TimeOfDay;

import '../models/day_schedule.dart';
import '../models/lapak.dart';
import '../models/lapak_stats.dart';

class WeekTotals {
  const WeekTotals(this.views, this.routes, this.wa);

  final int views;
  final int routes;
  final int wa;

  static const WeekTotals zero = WeekTotals(0, 0, 0);
}

/// Mengubah baris database ⇄ model aplikasi (murni, mudah dites).
class LapakMapper {
  LapakMapper._();

  static const List<String> dayNames = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
  ];
  static const List<String> dayShort = [
    'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// Tanggal hari ini di WITA (UTC+8), tanpa jam — sama dengan hitungan
  /// statistik harian di server.
  static DateTime witaToday([DateTime? now]) {
    final t = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 8));
    return DateTime(t.year, t.month, t.day);
  }

  /// 2026-11-24
  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

  // ------------------------------------------------------------- jam buka ----

  static TimeOfDay? parseTime(Object? v) {
    if (v is! String) return null;
    final parts = v.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return TimeOfDay(hour: h, minute: m);
  }

  static String formatTime(TimeOfDay t) => '${_two(t.hour)}:${_two(t.minute)}:00';

  /// Baris `lapak_hours` → jadwal 7 hari (kosong jika belum ada baris).
  static List<DaySchedule> scheduleFrom(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return const [];
    final byDay = {for (final r in rows) (r['day'] as num).toInt(): r};
    return [
      for (var d = 1; d <= 7; d++) _daySchedule(d, byDay[d]),
    ];
  }

  static DaySchedule _daySchedule(int day, Map<String, dynamic>? row) {
    final name = dayNames[day - 1];
    if (row == null) return DaySchedule(name: name, active: false);
    return DaySchedule(
      name: name,
      active: row['active'] as bool? ?? true,
      open: parseTime(row['open_time']) ?? const TimeOfDay(hour: 6, minute: 0),
      close:
          parseTime(row['close_time']) ?? const TimeOfDay(hour: 11, minute: 0),
    );
  }

  /// Jadwal → baris untuk tabel `lapak_hours`.
  static List<Map<String, dynamic>> hoursRows(
    String lapakId,
    List<DaySchedule> schedule,
  ) {
    return [
      for (var i = 0; i < schedule.length && i < 7; i++)
        {
          'lapak_id': lapakId,
          'day': i + 1,
          'active': schedule[i].active,
          'open_time': formatTime(schedule[i].open),
          'close_time': formatTime(schedule[i].close),
        },
    ];
  }

  // ---------------------------------------------------------------- lapak ----

  static Lapak fromRow(
    Map<String, dynamic> row, {
    WeekTotals totals = WeekTotals.zero,
  }) {
    List<Map<String, dynamic>> list(Object? v) => [
          for (final e in (v as List<dynamic>? ?? const []))
            Map<String, dynamic>.from(e as Map),
        ];

    final category = row['category'] as Map<String, dynamic>?;
    final photos = list(row['photos'])
      ..sort((a, b) => ((a['position'] as num?) ?? 0)
          .compareTo((b['position'] as num?) ?? 0));

    final status = switch (row['status']) {
      'approved' => LapakStatus.approved,
      'rejected' => LapakStatus.rejected,
      _ => LapakStatus.pending,
    };

    return Lapak(
      id: row['id'] as String,
      name: row['name'] as String,
      category: (category?['name'] as String?) ?? '',
      categoryId: row['category_id'] as String?,
      status: status,
      type: row['type'] == 'roaming' ? LapakType.roaming : LapakType.fixed,
      isOpen: row['is_open'] as bool? ?? false,
      views: totals.views,
      routeClicks: totals.routes,
      waClicks: totals.wa,
      rejectionReason:
          status == LapakStatus.rejected ? row['decision_note'] as String? : null,
      description: (row['description'] as String?) ?? '',
      whatsapp: (row['whatsapp'] as String?) ?? '',
      priceMin: (row['price_min'] as num?)?.toInt(),
      priceMax: (row['price_max'] as num?)?.toInt(),
      schedule: scheduleFrom(list(row['hours'])),
      latitude: (row['lat'] as num?)?.toDouble(),
      longitude: (row['lon'] as num?)?.toDouble(),
      photoPaths: [for (final p in photos) p['path'] as String],
    );
  }

  // ------------------------------------------------------------- statistik ----

  /// Jumlah dilihat / klik rute / klik WA pada 7 hari terakhir.
  static Map<String, WeekTotals> weekTotals(List<Map<String, dynamic>> rows) {
    final acc = <String, List<int>>{};
    for (final r in rows) {
      final a = acc.putIfAbsent(r['lapak_id'] as String, () => [0, 0, 0]);
      a[0] += (r['views'] as num?)?.toInt() ?? 0;
      a[1] += (r['route_clicks'] as num?)?.toInt() ?? 0;
      a[2] += (r['wa_clicks'] as num?)?.toInt() ?? 0;
    }
    return {
      for (final e in acc.entries) e.key: WeekTotals(e.value[0], e.value[1], e.value[2]),
    };
  }

  /// Baris `lapak_daily_stats` (30 hari terakhir) → grafik harian/mingguan.
  static LapakStats statsFrom(List<Map<String, dynamic>> rows, {DateTime? today}) {
    final end = today ?? witaToday();
    final byDay = {for (final r in rows) r['day'] as String: r};

    DateTime back(int n) => DateTime(end.year, end.month, end.day - n);
    int value(DateTime d, String key) =>
        ((byDay[dayKey(d)]?[key]) as num?)?.toInt() ?? 0;
    int sum(int days, String key) {
      var total = 0;
      for (var i = 0; i < days; i++) {
        total += value(back(i), key);
      }
      return total;
    }

    final days = [for (var i = 6; i >= 0; i--) back(i)];
    final weekly = [
      for (var w = 3; w >= 0; w--)
        [for (var i = 0; i < 7; i++) value(back(w * 7 + i), 'views')]
            .fold<int>(0, (a, b) => a + b),
    ];

    return LapakStats(
      daily: [for (final d in days) value(d, 'views')],
      dailyLabels: [for (final d in days) dayShort[d.weekday - 1]],
      weekly: weekly,
      views7: sum(7, 'views'),
      routeClicks7: sum(7, 'route_clicks'),
      waClicks7: sum(7, 'wa_clicks'),
      views30: sum(30, 'views'),
      routeClicks30: sum(30, 'route_clicks'),
      waClicks30: sum(30, 'wa_clicks'),
    );
  }
}
