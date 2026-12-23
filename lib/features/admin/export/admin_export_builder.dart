import '../data/admin_format.dart';
import '../data/admin_models.dart';
import '../data/admin_store.dart';
import 'export_models.dart';

/// Menyusun tabel ekspor dari data admin (tanpa format file — murni data).
///
/// Sengaja TIDAK memuat nomor WhatsApp, alamat lengkap, atau kata sandi —
/// hanya data yang diperlukan untuk rekap.
class AdminExportBuilder {
  AdminExportBuilder._();

  static List<ExportTable> build(AdminStore store, ExportOptions options) {
    final tables = <ExportTable>[];
    for (final section in ExportSection.values) {
      if (!options.sections.contains(section)) continue;
      switch (section) {
        case ExportSection.summary:
          tables.add(_summary(store));
        case ExportSection.trends:
          tables.addAll(_trends(store, options.trendWeeks));
        case ExportSection.submissions:
          tables.add(_submissions(store, options.submissionFilter));
        case ExportSection.users:
          tables.add(_users(store));
        case ExportSection.reports:
          tables.add(_reports(store));
        case ExportSection.catalog:
          tables.addAll(_catalog(store));
        case ExportSection.activity:
          tables.add(_activity(store));
      }
    }
    return tables;
  }

  // Nomor HP (+62/62/0 lalu 8..., boleh berpemisah), HP tanpa awalan, dan
  // telepon rumah (kode area 0xxx lalu nomor).
  static final RegExp _phone = RegExp(
    r'(?<!\d)(?:'
    r'(?:\+?62|0)[\s.()-]*8(?:[\s.()-]*\d){7,11}'
    r'|8\d{8,11}'
    r'|\(?0\d{2,3}\)?[\s.-]*\d{5,8}'
    r')(?!\d)',
  );

  /// Menyamarkan nomor telepon yang terlanjur ditulis admin di teks bebas.
  static String maskPhones(String text) =>
      text.replaceAll(_phone, '[nomor disamarkan]');

  static String submissionStatusLabel(SubmissionStatus s) => switch (s) {
        SubmissionStatus.pending => 'Menunggu',
        SubmissionStatus.approved => 'Disetujui',
        SubmissionStatus.rejected => 'Ditolak',
      };

  static String reportStatusLabel(ReportStatus s) => switch (s) {
        ReportStatus.open => 'Terbuka',
        ReportStatus.kept => 'Dipertahankan',
        ReportStatus.hidden => 'Disembunyikan',
      };

  static ExportTable _summary(AdminStore s) {
    final decided = s.approvedCount + s.rejectedCount;
    final rate = decided == 0
        ? 0.0
        : (s.approvedCount / decided * 1000).round() / 10;

    return ExportTable(
      name: 'Ringkasan',
      title: 'Ringkasan dashboard',
      headers: const ['Metrik', 'Nilai', 'Keterangan'],
      flex: const [3, 1, 4],
      rows: [
        [
          'Total pengguna',
          s.totalUsers,
          '${s.totalCustomers} pelanggan, ${s.totalMitra} mitra',
        ],
        ['Pengguna aktif', s.activeCount, ''],
        ['Pengguna dibatasi', s.restrictedCount, ''],
        ['Mitra terdaftar', s.totalMitra, 'Penyedia UMKM / jasa'],
        ['Total lapak', s.totalLapak, ''],
        ['Lapak disetujui', s.approvedCount, ''],
        ['Lapak ditolak', s.rejectedCount, ''],
        ['Pengajuan menunggu verifikasi', s.pendingCount, ''],
        [
          'Tingkat persetujuan (%)',
          rate,
          'Disetujui / (disetujui + ditolak)',
        ],
        [
          'Laporan konten terbuka',
          s.openCount(),
          'Kabar ${s.openCount(kind: ReportKind.news)}, '
              'ulasan ${s.openCount(kind: ReportKind.review)}',
        ],
        ['Informasi berstatus draf', s.draftCount, ''],
        ['Informasi terbit', s.publishedCount, ''],
        [
          'Kategori usaha aktif',
          s.activeCategoryCount,
          'dari ${s.categories.length} kategori',
        ],
      ],
    );
  }

  static List<ExportTable> _trends(AdminStore s, int weeks) {
    final n = weeks.clamp(1, AdminStore.historyWeeks);
    const metrics = [
      TrendMetric.submitted,
      TrendMetric.approved,
      TrendMetric.rejected,
      TrendMetric.newUsers,
      TrendMetric.reports,
    ];

    final totals = List<int>.filled(metrics.length, 0);
    final weekly = <List<Object>>[];
    for (var o = 0; o < n; o++) {
      final row = <Object>[AdminFormat.weekRange(s.weekStart(o))];
      for (var m = 0; m < metrics.length; m++) {
        final t = s.weekTotal(metrics[m], o);
        totals[m] += t;
        row.add(t);
      }
      weekly.add(row);
    }
    weekly.add(['Total $n minggu', ...totals]);

    final daily = <List<Object>>[];
    for (var o = n - 1; o >= 0; o--) {
      final start = s.weekStart(o);
      final values = {for (final m in metrics) m: s.weekValues(m, o)};
      for (var d = 0; d < 7; d++) {
        final date = DateTime(start.year, start.month, start.day + d);
        daily.add([
          AdminFormat.iso(date),
          AdminFormat.dayNamesLong[d],
          for (final m in metrics) values[m]![d],
        ]);
      }
    }

    return [
      ExportTable(
        name: 'Tren Mingguan',
        title: 'Tren mingguan ($n minggu terakhir)',
        headers: const [
          'Minggu',
          'Pengajuan masuk',
          'Disetujui',
          'Ditolak',
          'Pengguna baru',
          'Laporan konten',
        ],
        flex: const [4, 2, 2, 2, 2, 2],
        note: 'Hari dihitung dalam WITA. Baris pertama adalah minggu berjalan.',
        rows: weekly,
      ),
      ExportTable(
        name: 'Tren Harian',
        title: 'Rincian harian',
        headers: const [
          'Tanggal',
          'Hari',
          'Pengajuan masuk',
          'Disetujui',
          'Ditolak',
          'Pengguna baru',
          'Laporan konten',
        ],
        rows: daily,
        inPdf: false,
      ),
    ];
  }

  static ExportTable _submissions(AdminStore s, SubmissionStatus? filter) {
    final list = [
      for (final x in s.allSubmissions)
        if (filter == null || x.status == filter) x,
    ];
    final total = filter == null ? s.totalLapak : s.count(filter);
    final label = filter == null ? 'semua status' : submissionStatusLabel(filter);

    return ExportTable(
      name: 'Pengajuan Lapak',
      title: 'Pengajuan lapak ($label)',
      headers: const [
        'ID',
        'Nama lapak',
        'Pemilik',
        'Kategori',
        'Jenis',
        'Mode',
        'Diajukan',
        'Status',
        'Diputuskan',
        'Catatan keputusan',
      ],
      flex: const [2, 4, 3, 4, 2, 3, 3, 3, 3, 5],
      note: 'Memuat ${list.length} dari $total pengajuan. '
          'Nomor WhatsApp dan alamat tidak disertakan.',
      rows: [
        for (final x in list)
          [
            x.code,
            x.name,
            x.ownerName,
            x.categoryLabel,
            x.typeLabel,
            x.modeLabel,
            AdminFormat.long(x.submittedAt),
            submissionStatusLabel(x.status),
            x.decidedAt == null ? '' : AdminFormat.long(x.decidedAt!),
            maskPhones(x.note ?? ''),
          ],
      ],
    );
  }

  static ExportTable _users(AdminStore s) {
    return ExportTable(
      name: 'Pengguna',
      title: 'Pengguna & Mitra',
      headers: const [
        'Nama',
        'Email',
        'Jenis akun',
        'Status',
        'Jumlah lapak',
        'Alasan pembatasan',
      ],
      flex: const [3, 4, 2, 2, 2, 5],
      note: 'BERISI DATA PRIBADI (nama dan email) - simpan dengan aman. '
          'Memuat ${s.users.length} dari ${AdminFormat.number(s.totalUsers)} '
          'akun.',
      rows: [
        for (final u in s.users)
          [
            u.name,
            u.email,
            u.kindLabel,
            u.restricted ? 'Dibatasi' : 'Aktif',
            u.kind == AccountKind.mitra ? s.lapaksOf(u).length : 0,
            maskPhones(u.restrictionReason ?? ''),
          ],
      ],
    );
  }

  static ExportTable _reports(AdminStore s) {
    return ExportTable(
      name: 'Laporan Moderasi',
      title: 'Laporan moderasi',
      headers: const [
        'ID',
        'Jenis',
        'Lapak',
        'Alasan laporan',
        'Dilaporkan',
        'Status',
        'Catatan keputusan',
      ],
      flex: const [2, 2, 4, 4, 3, 3, 5],
      rows: [
        for (final r in s.allReports)
          [
            r.code,
            r.kindLabel,
            r.targetName,
            r.reasonTitle,
            AdminFormat.long(r.reportedAt),
            reportStatusLabel(r.status),
            maskPhones(r.decisionNote ?? ''),
          ],
      ],
    );
  }

  static List<ExportTable> _catalog(AdminStore s) {
    return [
      ExportTable(
        name: 'Kategori',
        title: 'Kategori usaha',
        headers: const ['Nama kategori', 'Kelompok', 'Status'],
        flex: const [4, 2, 2],
        rows: [
          for (final c in s.categories)
            [c.name, c.group, c.active ? 'Aktif' : 'Nonaktif'],
        ],
      ),
      ExportTable(
        name: 'Informasi',
        title: 'Informasi aplikasi',
        headers: const ['Judul', 'Jenis', 'Ditujukan untuk', 'Status'],
        flex: const [5, 2, 2, 2],
        rows: [
          for (final i in s.infos) [i.title, i.type, i.audience, i.statusLabel],
        ],
      ),
    ];
  }

  static ExportTable _activity(AdminStore s) {
    return ExportTable(
      name: 'Aktivitas',
      title: 'Riwayat aktivitas admin',
      headers: const ['Waktu', 'Aktivitas'],
      flex: const [3, 8],
      rows: [
        for (final a in s.activity) [AdminFormat.long(a.time), maskPhones(a.text)],
      ],
    );
  }
}
