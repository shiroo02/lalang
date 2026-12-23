import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/export/admin_export_builder.dart';
import '../lib/features/admin/export/export_models.dart';
import '../lib/features/admin/export/pdf_exporter.dart';
import '../lib/features/admin/export/xlsx_exporter.dart';
import 'admin_fixture.dart';

void main() {
  final store = fixtureStore();

  ExportTable find(List<ExportTable> tables, String name) =>
      tables.firstWhere((t) => t.name == name);

  group('Tren mingguan', () {
    test('minggu ini dimulai hari Minggu, juga saat hari ini Minggu', () {
      expect(store.weekStart(0), DateTime.utc(2026, 12, 20));
      expect(store.todayIndex, 3); // Rabu
      final sunday = AdminStore(today: DateTime.utc(2026, 12, 20));
      expect(sunday.weekStart(0), DateTime.utc(2026, 12, 20));
      expect(sunday.todayIndex, 0);
    });

    test('84 hari dari server terbagi tepat ke 12 minggu', () {
      const m = TrendMetric.approved;
      expect(store.weekValues(m, 11), [0, 1, 2, 3, 4, 5, 6]);
      expect(store.weekValues(m, 0), [77, 78, 79, 80, 81, 82, 83]);
    });

    test('tanpa data tren: nol, bukan galat', () {
      expect(AdminStore().weekTotal(TrendMetric.reports, 0), 0);
    });
  });

  group('Tabel ekspor', () {
    final all = AdminExportBuilder.build(
      store,
      ExportOptions(sections: {...ExportSection.values}, trendWeeks: 8),
    );

    test('semua bagian menghasilkan tabel', () {
      expect(
        all.map((t) => t.name),
        containsAll([
          'Ringkasan',
          'Tren Mingguan',
          'Tren Harian',
          'Pengajuan Lapak',
          'Pengguna',
          'Laporan Moderasi',
          'Kategori',
          'Informasi',
          'Aktivitas',
        ]),
      );
    });

    test('ringkasan: total lapak cocok dengan store', () {
      final row = find(all, 'Ringkasan')
          .rows
          .firstWhere((r) => r.first == 'Total lapak');
      expect(row[1], store.totalLapak);
    });

    test('tren: 8 minggu + baris total, harian = 8 x 7', () {
      expect(find(all, 'Tren Mingguan').rows.length, 8 + 1);
      expect(find(all, 'Tren Harian').rows.length, 8 * 7);
      expect(find(all, 'Tren Harian').inPdf, isFalse);
    });

    test('pengajuan: jumlah baris mengikuti filter status', () {
      final semua = find(all, 'Pengajuan Lapak');
      expect(semua.rows.length, store.allSubmissions.length);

      final pending = AdminExportBuilder.build(
        store,
        const ExportOptions(
          sections: {ExportSection.submissions},
          submissionFilter: SubmissionStatus.pending,
        ),
      ).single;
      expect(
        pending.rows.length,
        store.submissionsBy(SubmissionStatus.pending).length,
      );
    });

    test('data sensitif tidak ikut: tanpa WhatsApp, alamat, kata sandi', () {
      for (final t in all) {
        for (final h in t.headers) {
          final lower = h.toLowerCase();
          expect(lower.contains('whatsapp'), isFalse, reason: t.name);
          expect(lower.contains('alamat'), isFalse, reason: t.name);
          expect(lower.contains('sandi'), isFalse, reason: t.name);
        }
      }
      // Isi selnya juga, bukan hanya judul kolom.
      final cells = [for (final t in all) for (final r in t.rows) ...r].join('|');
      expect(cells, isNot(contains('081299998888')));
      expect(cells, isNot(contains('Jalan Rahasia')));
      expect(find(all, 'Pengguna').note, contains('DATA PRIBADI'));
    });

    test('nomor telepon di teks catatan disamarkan', () {
      const mask = '[nomor disamarkan]';
      for (final n in [
        '081234567890',
        '0812-3456-7890',
        '0812 3456 789',
        '+62 812 3456 7890',
        '6281234567890',
        '+62(812)34567890',
        '81234567890',
        '0426-21234',
        '(0426) 212345',
      ]) {
        expect(AdminExportBuilder.maskPhones('WA $n ya'), 'WA $mask ya',
            reason: n);
      }
      // Bukan nomor telepon: jangan dirusak.
      for (final s in [
        'LP-0001 ditolak 2026-12-23, 09.45',
        'Buka 08.00-20.00',
        'Rp 850.000.000',
        'RP-071: konten disembunyikan.',
        'Pasal 27 ayat 3',
      ]) {
        expect(AdminExportBuilder.maskPhones(s), s);
      }
      final cells =
          [for (final t in all) for (final r in t.rows) ...r].join('|');
      expect(cells, isNot(contains('9999')));
      expect(mask.allMatches(cells).length, 3);
    });

    test('setiap baris selebar judul kolomnya', () {
      for (final t in all) {
        for (final r in t.rows) {
          expect(r.length, t.headers.length, reason: t.name);
        }
      }
    });
  });

  group('Berkas', () {
    final tables = AdminExportBuilder.build(
      store,
      ExportOptions(sections: {...ExportSection.values}),
    );

    test('PDF valid (diawali %PDF)', () async {
      final bytes = await PdfExporter.build(tables, generatedAt: '21 Nov 2026');
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    test('Excel valid (berkas zip diawali PK)', () {
      final bytes = XlsxExporter.build(tables);
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(2)), 'PK');
    });
  });
}
