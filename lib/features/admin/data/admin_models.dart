enum SubmissionStatus { pending, approved, rejected }

/// Pengajuan verifikasi lapak dari Mitra.
class LapakSubmission {
  const LapakSubmission({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.categoryLabel,
    required this.typeLabel,
    required this.isRoaming,
    required this.whatsapp,
    required this.address,
    required this.submittedAt,
    this.photoAsset,
    this.status = SubmissionStatus.pending,
    this.isOpen = false,
    this.note,
    this.decidedAt,
  });

  final String id; // LP-0329
  final String name;
  final String ownerName;
  final String categoryLabel; // Toko kebutuhan harian
  final String typeLabel; // Toko | UMKM | Jasa
  final bool isRoaming;
  final String whatsapp;
  final String address;
  final DateTime submittedAt;
  final String? photoAsset;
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

  LapakSubmission copyWith({
    SubmissionStatus? status,
    String? note,
    DateTime? decidedAt,
  }) {
    return LapakSubmission(
      id: id,
      name: name,
      ownerName: ownerName,
      categoryLabel: categoryLabel,
      typeLabel: typeLabel,
      isRoaming: isRoaming,
      whatsapp: whatsapp,
      address: address,
      submittedAt: submittedAt,
      photoAsset: photoAsset,
      status: status ?? this.status,
      isOpen: isOpen,
      note: note ?? this.note,
      decidedAt: decidedAt ?? this.decidedAt,
    );
  }
}

enum ReportKind { news, review }

enum ReportStatus { open, kept, hidden }

/// Laporan pelanggan terhadap Kabar Lapak atau ulasan.
class ContentReport {
  const ContentReport({
    required this.id,
    required this.kind,
    required this.targetName,
    required this.reasonTitle,
    required this.reasonQuote,
    required this.reportedAt,
    required this.contentTitle,
    required this.contentBody,
    required this.publishedAt,
    this.newsId,
    this.status = ReportStatus.open,
    this.decisionNote,
  });

  final String id; // RP-071
  final ReportKind kind;
  final String targetName; // nama lapak
  final String reasonTitle;
  final String reasonQuote;
  final DateTime reportedAt;
  final String contentTitle;
  final String contentBody;
  final DateTime publishedAt;

  /// Jika kabar nyata di aplikasi: menyembunyikan laporan ikut menyembunyikannya.
  final String? newsId;
  final ReportStatus status;
  final String? decisionNote;

  String get kindLabel => kind == ReportKind.news ? 'Kabar' : 'Ulasan';

  ContentReport copyWith({ReportStatus? status, String? decisionNote}) {
    return ContentReport(
      id: id,
      kind: kind,
      targetName: targetName,
      reasonTitle: reasonTitle,
      reasonQuote: reasonQuote,
      reportedAt: reportedAt,
      contentTitle: contentTitle,
      contentBody: contentBody,
      publishedAt: publishedAt,
      newsId: newsId,
      status: status ?? this.status,
      decisionNote: decisionNote ?? this.decisionNote,
    );
  }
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

  final String id;
  final String name;
  final String email;
  final AccountKind kind;
  final bool restricted;
  final String? restrictionReason;

  String get kindLabel => kind == AccountKind.mitra ? 'Mitra' : 'Pelanggan';

  AdminUser copyWith({bool? restricted, String? restrictionReason}) {
    return AdminUser(
      id: id,
      name: name,
      email: email,
      kind: kind,
      restricted: restricted ?? this.restricted,
      restrictionReason: restricted == false
          ? null
          : (restrictionReason ?? this.restrictionReason),
    );
  }
}

class InfoItem {
  const InfoItem({
    required this.id,
    required this.title,
    required this.type,
    required this.audience,
    required this.body,
    this.published = false,
  });

  final String id;
  final String title;
  final String type; // Panduan | Artikel | Pengumuman | Kebijakan | Bantuan
  final String audience; // Semua | Pelanggan | Mitra
  final String body;
  final bool published;

  String get statusLabel => published ? 'Terbit' : 'Draf';
}

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.group,
    this.active = true,
  });

  final String id;
  final String name;
  final String group; // Toko | UMKM | Jasa
  final bool active;

  CategoryItem copyWith({String? name, String? group, bool? active}) {
    return CategoryItem(
      id: id,
      name: name ?? this.name,
      group: group ?? this.group,
      active: active ?? this.active,
    );
  }
}

class ActivityEntry {
  const ActivityEntry(this.time, this.text);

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

  /// Kenaikan dianggap kabar baik? (laporan & penolakan: sebaliknya)
  bool get goodWhenUp =>
      this != TrendMetric.rejected && this != TrendMetric.reports;
}
