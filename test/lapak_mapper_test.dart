import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/mitra/data/lapak_mapper.dart';
import '../lib/features/mitra/models/day_schedule.dart';
import '../lib/features/mitra/models/lapak.dart';
import '../lib/features/mitra/models/lapak_stats.dart';

void main() {
  Map<String, dynamic> row({String status = 'approved', String? note}) => {
        'id': 'abc-123',
        'name': 'Toko Sembako Bu Sari',
        'category_id': 'cat-1',
        'category': {'id': 'cat-1', 'name': 'Sembako'},
        'type': 'roaming',
        'status': status,
        'decision_note': note,
        'is_open': true,
        'description': 'Menjual kebutuhan harian',
        'whatsapp': '081234567890',
        'price_min': 5000,
        'price_max': 50000,
        'lat': -2.852855,
        'lon': 118.803236,
        'hours': [
          {'day': 1, 'active': true, 'open_time': '06:00:00', 'close_time': '17:30:00'},
          {'day': 7, 'active': false, 'open_time': '06:00:00', 'close_time': '11:00:00'},
        ],
        'photos': [
          {'path': 'u/l/b.jpg', 'position': 1},
          {'path': 'u/l/a.jpg', 'position': 0},
        ],
      };

  group('Baris database → Lapak', () {
    test('memetakan kolom, relasi, dan foto berurutan', () {
      final l = LapakMapper.fromRow(row());
      expect(l.id, 'abc-123');
      expect(l.category, 'Sembako');
      expect(l.categoryId, 'cat-1');
      expect(l.type, LapakType.roaming);
      expect(l.status, LapakStatus.approved);
      expect(l.isOpen, isTrue);
      expect(l.priceMin, 5000);
      expect(l.latitude, closeTo(-2.852855, 1e-9));
      expect(l.photoPaths, ['u/l/a.jpg', 'u/l/b.jpg']); // urut position
    });

    test('alasan penolakan hanya untuk lapak yang ditolak', () {
      expect(LapakMapper.fromRow(row(status: 'approved', note: 'ok')).rejectionReason, isNull);
      expect(
        LapakMapper.fromRow(row(status: 'rejected', note: 'Foto buram')).rejectionReason,
        'Foto buram',
      );
      expect(LapakMapper.fromRow(row(status: 'pending')).status, LapakStatus.pending);
    });

    test('relasi kosong / hilang tidak membuat galat', () {
      final l = LapakMapper.fromRow({
        'id': 'x',
        'name': 'Lapak Uji',
        'type': 'fixed',
        'status': 'pending',
        'lat': 1.0,
        'lon': 2.0,
      });
      expect(l.category, '');
      expect(l.photoPaths, isEmpty);
      expect(l.schedule, isEmpty);
    });
  });

  group('Jam buka', () {
    test('baris jam → jadwal 7 hari (hari tanpa baris = libur)', () {
      final l = LapakMapper.fromRow(row());
      expect(l.schedule.length, 7);
      expect(l.schedule[0].name, 'Senin');
      expect(l.schedule[0].active, isTrue);
      expect(l.schedule[0].close, const TimeOfDay(hour: 17, minute: 30));
      expect(l.schedule[1].active, isFalse); // Selasa tidak ada barisnya
      expect(l.schedule[6].name, 'Minggu');
      expect(l.schedule[6].active, isFalse);
    });

    test('jadwal → baris tabel memakai hari 1–7 dan format HH:MM:00', () {
      final rows = LapakMapper.hoursRows('L1', [
        DaySchedule(
          name: 'Senin',
          active: true,
          open: const TimeOfDay(hour: 6, minute: 5),
          close: const TimeOfDay(hour: 17, minute: 0),
        ),
        DaySchedule(name: 'Selasa', active: false),
      ]);
      expect(rows.length, 2);
      expect(rows[0]['day'], 1);
      expect(rows[0]['open_time'], '06:05:00');
      expect(rows[0]['close_time'], '17:00:00');
      expect(rows[1]['day'], 2);
      expect(rows[1]['active'], isFalse);
      expect(rows.every((r) => r['lapak_id'] == 'L1'), isTrue);
    });
  });

  group('Statistik', () {
    test('zona waktu WITA: 20.00 UTC sudah keesokan harinya', () {
      expect(
        LapakMapper.witaToday(DateTime.utc(2026, 11, 23, 20, 0)),
        DateTime(2026, 11, 24),
      );
      expect(
        LapakMapper.witaToday(DateTime.utc(2026, 11, 23, 10, 0)),
        DateTime(2026, 11, 23),
      );
    });

    test('total 7 hari per lapak', () {
      final totals = LapakMapper.weekTotals([
        {'lapak_id': 'a', 'views': 5, 'route_clicks': 2, 'wa_clicks': 1},
        {'lapak_id': 'a', 'views': 3, 'route_clicks': 1, 'wa_clicks': 0},
        {'lapak_id': 'b', 'views': 9, 'route_clicks': 0, 'wa_clicks': 4},
      ]);
      expect(totals['a']!.views, 8);
      expect(totals['a']!.routes, 3);
      expect(totals['b']!.wa, 4);
    });

    test('grafik harian & mingguan dari baris 30 hari', () {
      // Hari ini = Selasa, 24 Nov 2026.
      final stats = LapakMapper.statsFrom([
        {'day': '2026-11-24', 'views': 5, 'route_clicks': 2, 'wa_clicks': 1},
        {'day': '2026-11-18', 'views': 3, 'route_clicks': 1, 'wa_clicks': 0},
        {'day': '2026-11-17', 'views': 4, 'route_clicks': 0, 'wa_clicks': 0},
        {'day': '2026-10-30', 'views': 6, 'route_clicks': 4, 'wa_clicks': 2},
      ], today: DateTime(2026, 11, 24));

      expect(stats.daily, [3, 0, 0, 0, 0, 0, 5]);
      expect(stats.dailyLabels, ['Rab', 'Kam', 'Jum', 'Sab', 'Min', 'Sen', 'Sel']);
      expect(stats.weekly, [6, 0, 4, 8]); // terlama → minggu ini
      expect(stats.routeClicks7, 3);
      expect(stats.waClicks7, 1);
      expect(stats.routeClicks30, 7);
      expect(stats.waClicks30, 3);
    });

    test('dilihat, klik rute, dan klik WA memakai rentang hari yang sama', () {
      // Satu dari tiap jenis per hari selama 31 hari: tepat 7 dan 30 yang dihitung.
      final stats = LapakMapper.statsFrom([
        for (var i = 0; i < 31; i++)
          {
            'day': LapakMapper.dayKey(DateTime(2026, 11, 24 - i)),
            'views': 1,
            'route_clicks': 1,
            'wa_clicks': 1,
          },
      ], today: DateTime(2026, 11, 24));

      expect([stats.views7, stats.routeClicks7, stats.waClicks7], [7, 7, 7]);
      expect([stats.views30, stats.routeClicks30, stats.waClicks30], [30, 30, 30]);
      expect(stats.weekly, [7, 7, 7, 7]); // grafik tetap 4 minggu penuh
    });

    test('tanpa data → semua nol', () {
      final stats = LapakMapper.statsFrom(const [], today: DateTime(2026, 11, 24));
      expect(stats.daily, everyElement(0));
      expect(stats.weekly, everyElement(0));
      expect(stats.routeClicks30, 0);
      expect(LapakStats.zero.daily.length, 7);
    });
  });
}
