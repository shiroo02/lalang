import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/export/admin_export_builder.dart';
import '../lib/features/admin/export/export_models.dart';
import '../lib/features/admin/export/pdf_exporter.dart';
import '../lib/features/admin/export/xlsx_exporter.dart';

void main() {
  final store = AdminStore.instance;

  ExportTable find(List<ExportTable> tables, String name) =>
      tables.firstWhere((t) => t.name == name);

  group('Tren mingguan', () {
    test('minggu terbaru dimulai Minggu 15 Nov 2026', () {
      final start = store.weekStart(0);
      expect(start, DateTime(2026, 11, 15));
      expect(start.weekday, DateTime.sunday);
    });

    test('data riwayat tetap (deterministik) dan 7 hari per minggu', () {
      for (final m in TrendMetric.values) {
        for (var o = 0; o < AdminStore.historyWeeks; o++) {
          final a = store.weekValues(m, o);
          expect(a.length, 7);
          expect(a, store.weekValues(m, o));
          expect(a.every((v) => v >= 0), isTrue);
        }
      }
    });

    test('minggu ini untuk pengajuan disetujui berjumlah 79 (awal)', () {
      expect(store.weekTotal(TrendMetric.approved, 0) >= 79, isTrue);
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
      expect(find(all, 'Pengguna').note, contains('DATA PRIBADI'));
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
