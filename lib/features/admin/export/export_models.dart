import '../data/admin_models.dart';

enum ExportFormat {
  pdf('PDF', 'pdf', 'application/pdf'),
  xlsx(
    'Excel (.xlsx)',
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );

  const ExportFormat(this.label, this.ext, this.mime);

  final String label;
  final String ext;
  final String mime;
}

/// Bagian data yang bisa dipilih admin untuk diekspor.
enum ExportSection {
  summary(
    'Ringkasan dashboard',
    'Angka utama: pengguna, mitra, lapak, tingkat persetujuan, dan laporan.',
    recommended: true,
  ),
  trends(
    'Tren mingguan',
    'Riwayat pengajuan masuk, disetujui, ditolak, pengguna baru, dan laporan '
        'per minggu (Excel juga memuat rincian harian).',
    recommended: true,
  ),
  submissions(
    'Pengajuan lapak',
    'Daftar pengajuan verifikasi beserta status dan alasan keputusan.',
    recommended: true,
  ),
  reports(
    'Laporan moderasi',
    'Laporan Kabar Lapak dan ulasan beserta keputusan admin.',
    recommended: true,
  ),
  catalog(
    'Kategori & informasi',
    'Daftar kategori usaha dan informasi aplikasi (draf / terbit).',
  ),
  users(
    'Pengguna & Mitra',
    'Daftar akun beserta jenis dan status (tanpa nomor telepon).',
    sensitive: true,
  ),
  activity(
    'Riwayat aktivitas admin',
    'Catatan tindakan admin sebagai bahan audit.',
  );

  const ExportSection(
    this.label,
    this.description, {
    this.recommended = false,
    this.sensitive = false,
  });

  final String label;
  final String description;

  /// Disarankan untuk rekap rutin.
  final bool recommended;

  /// Memuat data pribadi — perlu disimpan dengan hati-hati.
  final bool sensitive;
}

class ExportOptions {
  const ExportOptions({
    required this.sections,
    this.trendWeeks = 8,
    this.submissionFilter,
  });

  final Set<ExportSection> sections;

  /// Berapa minggu ke belakang pada tren mingguan.
  final int trendWeeks;

  /// `null` = semua status.
  final SubmissionStatus? submissionFilter;
}

/// Satu tabel hasil ekspor (satu lembar di Excel, satu bagian di PDF).
/// Sel berupa String / int / double agar angka tetap angka di Excel.
class ExportTable {
  const ExportTable({
    required this.name,
    required this.title,
    required this.headers,
    required this.rows,
    this.note,
    this.flex,
    this.inPdf = true,
    this.inXlsx = true,
  });

  /// Nama lembar Excel (maks. 31 karakter, tanpa karakter khusus).
  final String name;
  final String title;
  final List<String> headers;
  final List<List<Object>> rows;
  final String? note;

  /// Bobot lebar kolom di PDF (opsional).
  final List<int>? flex;
  final bool inPdf;
  final bool inXlsx;
}
