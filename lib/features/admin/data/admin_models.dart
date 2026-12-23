import 'package:latlong2/latlong.dart';

import '../../news/models/lapak_news.dart';

enum SubmissionStatus { pending, approved, rejected }

/// Pengajuan verifikasi lapak dari Mitra.
class LapakSubmission {
  const LapakSubmission({
    required this.id,
    required this.code,
    required this.ownerId,
    required this.name,
    required this.ownerName,
    required this.categoryLabel,
    required this.typeLabel,
    required this.isRoaming,
    required this.whatsapp,
    required this.address,
    required this.submittedAt,
    this.point,
    this.photoPaths = const [],
    this.status = SubmissionStatus.pending,
    this.isOpen = false,
    this.note,
    this.decidedAt,
  });

  /// Baris `lapak` beserta relasi owner, category, dan photos.
  factory LapakSubmission.fromRow(Map<String, dynamic> r) {
    final category = r['category'] as Map?;
    final address = (r['address'] as String? ?? '').trim();
    final decidedAt = r['decided_at'] as String?;
    return LapakSubmission(
      id: r['id'] as String,
      code: 'LP-${'${r['seq']}'.padLeft(4, '0')}',
      ownerId: r['owner_id'] as String,
      name: r['name'] as String,
      ownerName: (r['owner'] as Map?)?['full_name'] as String? ?? '-',
      categoryLabel: category?['name'] as String? ?? 'Tanpa kategori',
      typeLabel: groupLabel(category?['grp'] as String?),
      isRoaming: r['type'] == 'roaming',
      whatsapp: r['whatsapp'] as String,
      address: '${address.isEmpty ? 'Tanpa alamat' : address} '
          '(${r['lat']}, ${r['lon']})',
      submittedAt: DateTime.parse(r['created_at'] as String).toLocal(),
      point: LatLng((r['lat'] as num).toDouble(), (r['lon'] as num).toDouble()),
      photoPaths: LapakNews.pathsFrom(r['photos']),
      status: SubmissionStatus.values.byName(r['status'] as String),
      isOpen: r['is_open'] as bool,
      note: r['decision_note'] as String?,
      decidedAt:
          decidedAt == null ? null : DateTime.parse(decidedAt).toLocal(),
    );
  }

  final String id;
  final String code; // LP-0329
  final String ownerId;
  final String name;
  final String ownerName;
  final String categoryLabel; // Toko kebutuhan harian
  final String typeLabel; // Toko | UMKM | Jasa
  final bool isRoaming;
  final String whatsapp;
  final String address;
  final DateTime submittedAt;
  final LatLng? point;
  final List<String> photoPaths;
  final SubmissionStatus status;
  final bool isOpen;
  final String? note;
  final DateTime? decidedAt;

  String get modeLabel => isRoaming ? 'Keliling' : 'Lokasi tetap';

  /// "Toko · Rina Wati" / "Jasa keliling · Dimas Putra"
  String get queueLine => '$typeLabel${isRoaming ? ' keliling' : ''} · $ownerName';

  /// "Toko · Lokasi tetap · Rina Wati"
  String get detailLine => '$typeLabel · $modeLabel · $ownerName';

  /// Urutan: yang sudah diputuskan menurut waktu keputusan.
  DateTime get sortKey => decidedAt ?? submittedAt;
}

/// Kelompok kategori di database → label tampilan.
String groupLabel(String? grp) => switch (grp) {
      'toko' => 'Toko',
      'jasa' => 'Jasa',
      _ => 'UMKM',
    };

enum ReportKind { news, review }

enum ReportStatus { open, kept, hidden }

/// Laporan pelanggan terhadap Kabar Lapak atau ulasan.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.code,
    required this.kind,
    required this.targetName,
    required this.reasonTitle,
    required this.reasonQuote,
    required this.reportedAt,
    required this.contentTitle,
    required this.contentBody,
    required this.publishedAt,
    this.contentHidden = false,
    this.status = ReportStatus.open,
    this.decisionNote,
  });

  /// Baris `reports` beserta relasi news atau review (dan lapaknya).
  factory ContentReport.fromRow(Map<String, dynamic> r) {
    final kind = ReportKind.values.byName(r['kind'] as String);
    final content = r[kind.name] as Map;
    final note = (r['note'] as String? ?? '').trim();
    return ContentReport(
      id: r['id'] as String,
      code: 'RP-${'${r['seq']}'.padLeft(3, '0')}',
      kind: kind,
      targetName: (content['lapak'] as Map?)?['name'] as String? ?? '-',
      reasonTitle: r['reason'] as String,
      reasonQuote:
          note.isEmpty ? 'Tidak ada keterangan tambahan dari pelapor.' : note,
      reportedAt: DateTime.parse(r['created_at'] as String).toLocal(),
      contentTitle: kind == ReportKind.news
          ? content['title'] as String
          : '${content['author_name']} · ${content['rating']}/5',
      contentBody: content['body'] as String? ?? '',
      publishedAt: DateTime.parse(content['created_at'] as String).toLocal(),
      contentHidden: content['hidden'] as bool,
      status: ReportStatus.values.byName(r['status'] as String),
      decisionNote: r['decision_note'] as String?,
    );
  }

  final String id;
  final String code; // RP-071
  final ReportKind kind;
  final String targetName; // nama lapak
  final String reasonTitle;
  final String reasonQuote;
  final DateTime reportedAt;
  final String contentTitle;
  final String contentBody;
  final DateTime publishedAt;

  /// Sudah disembunyikan lewat laporan lain atas konten yang sama.
  final bool contentHidden;
  final ReportStatus status;
  final String? decisionNote;

  String get kindLabel => kind == ReportKind.news ? 'Kabar' : 'Ulasan';
}

enum AccountKind { customer, mitra }

class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.kind,
    this.restricted = false,
    this.restrictionReason,
  });

  /// Baris `profiles` (akun admin tidak pernah dimuat ke daftar ini).
  factory AdminUser.fromRow(Map<String, dynamic> r) => AdminUser(
        id: r['id'] as String,
        name: r['full_name'] as String? ?? '-',
        email: r['email'] as String? ?? '-',
        kind: r['role'] == 'mitra' ? AccountKind.mitra : AccountKind.customer,
        restricted: r['status'] == 'restricted',
        restrictionReason: r['restriction_reason'] as String?,
      );

  final String id;
  final String name;
  final String email;
  final AccountKind kind;
  final bool restricted;
  final String? restrictionReason;

  String get kindLabel => kind == AccountKind.mitra ? 'Mitra' : 'Pelanggan';
}

String _capitalize(String s) => s[0].toUpperCase() + s.substring(1);

class InfoItem {
  const InfoItem({
    required this.id,
    required this.title,
    required this.type,
    required this.audience,
    required this.body,
    this.published = false,
    this.publishedAt,
  });

  factory InfoItem.fromRow(Map<String, dynamic> r) => InfoItem(
        id: r['id'] as String,
        title: r['title'] as String,
        type: _capitalize(r['kind'] as String),
        audience: _capitalize(r['audience'] as String),
        body: r['body'] as String,
        published: r['published'] as bool,
        publishedAt: DateTime.tryParse(r['published_at'] as String? ?? '')
            ?.toLocal(),
      );

  final String id; // kosong = belum tersimpan
  final String title;
  final String type; // Panduan | Artikel | Pengumuman | Kebijakan | Bantuan
  final String audience; // Semua | Pelanggan | Mitra
  final String body;
  final bool published;

  final DateTime? publishedAt;

  String get statusLabel => published ? 'Terbit' : 'Draf';
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.group,
    this.active = true,
    this.sortOrder = 0,
    this.iconPath,
  });

  factory CategoryItem.fromRow(Map<String, dynamic> r) => CategoryItem(
        id: r['id'] as String,
        name: r['name'] as String,
        group: groupLabel(r['grp'] as String),
        active: r['active'] as bool,
        sortOrder: r['sort_order'] as int,
        iconPath: r['icon_path'] as String?,
      );

  final String id;
  final String name;
  final String group; // Toko | UMKM | Jasa
  final bool active;
  final int sortOrder;

  /// Path di bucket `category-icons`; null = ikon bawaan.
  final String? iconPath;
}

class ActivityEntry {
  const ActivityEntry(this.time, this.text);

  factory ActivityEntry.fromRow(Map<String, dynamic> r) => ActivityEntry(
        DateTime.parse(r['created_at'] as String).toLocal(),
        r['text'] as String,
      );

  final DateTime time;
  final String text;
}

/// Data yang ditampilkan pada grafik tren mingguan di Beranda.
enum TrendMetric {
  approved('Pengajuan disetujui', 'Disetujui', 'pengajuan'),
  submitted('Pengajuan masuk', 'Masuk', 'pengajuan'),
  rejected('Pengajuan ditolak', 'Ditolak', 'pengajuan'),
  newUsers('Pengguna baru', 'Pengguna baru', 'pengguna'),
  reports('Laporan konten', 'Laporan', 'laporan');

  const TrendMetric(this.label, this.chip, this.unit);

  final String label;
  final String chip;
  final String unit;

  /// Nama metrik pada RPC `admin_trend`.
  String get dbName => this == TrendMetric.newUsers ? 'new_users' : name;

  /// Kenaikan dianggap kabar baik? (laporan & penolakan: sebaliknya)
  bool get goodWhenUp =>
      this != TrendMetric.rejected && this != TrendMetric.reports;
}
