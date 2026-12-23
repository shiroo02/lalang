import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../../news/data/news_store.dart';
import 'admin_models.dart';
import 'admin_repository.dart';

/// Salinan data admin dari server untuk tampilan. Setiap tindakan dikirim ke
/// server, lalu semua data dimuat ulang agar angka-angkanya selalu cocok.
class AdminStore extends ChangeNotifier {
  /// Dipakai lewat [instance]; tes mengisi datanya sendiri.
  AdminStore({List<LapakSubmission> submissions = const []})
      : _submissions = submissions {
    _seed();
  }

  static final AdminStore instance = AdminStore();

  // Jumlah yang tidak ditampilkan satu per satu (data contoh).
  static const int _baseCustomers = 1062;
  static const int _baseMitra = 186;
  static const int _baseRestricted = 8;

  static const List<String> infoTypes = [
    'Panduan', 'Artikel', 'Pengumuman', 'Kebijakan', 'Bantuan',
  ];
  static const List<String> audiences = ['Semua', 'Pelanggan', 'Mitra'];
  static const List<String> categoryGroups = ['Toko', 'UMKM', 'Jasa'];

  List<LapakSubmission> _submissions;
  final List<ContentReport> _reports = [];
  final List<AdminUser> _users = [];
  final List<InfoItem> _infos = [];
  final List<CategoryItem> _categories = [];
  final List<ActivityEntry> _activity = [];

  int _deletedCustomers = 0;
  int _deletedMitra = 0;
  int _seedRestricted = 0;
  int _seq = 100;
  int _reportSeq = 71;
  final Set<String> _reportedKeys = {};
  String? _focusSubmissionId;

  void _seed() {
    DateTime d(int day, int h, int m) => DateTime(2026, 11, day, h, m);

    _reports.addAll([
      ContentReport(
        id: 'RP-071',
        kind: ReportKind.news,
        targetName: 'Kopi Street',
        reasonTitle: 'Dugaan promo menyesatkan',
        reasonQuote:
            'Harga promo disebut berlaku semua varian, tetapi syaratnya tidak dijelaskan.',
        reportedAt: d(21, 9, 15),
        contentTitle: 'Promo kopi sore',
        contentBody: 'Semua varian kopi Rp 10.000. Berlaku hari ini!',
        publishedAt: d(21, 8, 30),
        newsId: 'seed_u2',
      ),
      ContentReport(
        id: 'RP-070',
        kind: ReportKind.review,
        targetName: 'Toko Roti Pagi',
        reasonTitle: 'Spam berulang',
        reasonQuote: 'Ulasan yang sama muncul beberapa kali dari akun berbeda.',
        reportedAt: d(21, 8, 25),
        contentTitle: 'Ulasan oleh Budi · 5 ★',
        contentBody: 'Roti terbaik! Kunjungi tokosaya123 untuk diskon besar.',
        publishedAt: d(21, 7, 50),
      ),
      ContentReport(
        id: 'RP-069',
        kind: ReportKind.news,
        targetName: 'Laundry Bersih',
        reasonTitle: 'Kontak tidak relevan',
        reasonQuote: 'Nomor yang dicantumkan bukan nomor laundry.',
        reportedAt: d(20, 17, 40),
        contentTitle: 'Diskon cuci kiloan',
        contentBody:
            'Cuci kiloan diskon 20% minggu ini. Hubungi kami untuk jemput antar.',
        publishedAt: d(20, 15, 10),
      ),
      ContentReport(
        id: 'RP-068',
        kind: ReportKind.review,
        targetName: 'Kedai Bakso Mas Eko',
        reasonTitle: 'Bahasa kasar',
        reasonQuote: 'Ulasan memuat kata-kata kasar kepada pemilik.',
        reportedAt: d(20, 11, 5),
        contentTitle: 'Ulasan oleh Anonim · 1 ★',
        contentBody: 'Pelayanan lambat sekali, penjualnya menyebalkan!',
        publishedAt: d(20, 10, 20),
      ),
      ContentReport(
        id: 'RP-067',
        kind: ReportKind.news,
        targetName: 'Jajanan Sehat',
        reasonTitle: 'Foto tidak sesuai produk',
        reasonQuote: 'Foto yang dipakai terlihat bukan produk yang dijual.',
        reportedAt: d(19, 15, 30),
        contentTitle: 'Stok camilan baru tersedia',
        contentBody: 'Granola dan camilan sehat tersedia lagi.',
        publishedAt: d(19, 13, 0),
        newsId: 'seed_u1',
      ),
      ContentReport(
        id: 'RP-066',
        kind: ReportKind.review,
        targetName: 'Servis Elektronik Dimas',
        reasonTitle: 'Ulasan tidak relevan',
        reasonQuote: 'Ulasan membahas toko lain, bukan layanan ini.',
        reportedAt: d(19, 9, 10),
        contentTitle: 'Ulasan oleh Sari · 4 ★',
        contentBody: 'Kopinya enak, tempatnya nyaman.',
        publishedAt: d(18, 20, 40),
      ),
      ContentReport(
        id: 'RP-065',
        kind: ReportKind.news,
        targetName: 'Toko Sembako Bu Sari',
        reasonTitle: 'Informasi stok tidak akurat',
        reasonQuote:
            'Stok disebut tersedia, tetapi barang sudah habis saat didatangi.',
        reportedAt: d(18, 14, 20),
        contentTitle: 'Stok beras & telur baru datang',
        contentBody: 'Beras dan telur baru tersedia. Yuk, mampir ke toko hari ini!',
        publishedAt: d(18, 11, 0),
      ),
    ]);

    _users.addAll(const [
      AdminUser(
        id: 'u-ranif',
        name: 'Ranif Selamat',
        email: 'ranif@email.com',
        kind: AccountKind.mitra,
      ),
      AdminUser(
        id: 'u-dina',
        name: 'Dina Putri',
        email: 'dina@email.com',
        kind: AccountKind.customer,
      ),
      AdminUser(
        id: 'u-rina',
        name: 'Rina Wati',
        email: 'rina@email.com',
        kind: AccountKind.mitra,
      ),
      AdminUser(
        id: 'u-fajar',
        name: 'Fajar Adi',
        email: 'fajar@email.com',
        kind: AccountKind.customer,
        restricted: true,
        restrictionReason: 'Berulang kali mengirim ulasan spam.',
      ),
      AdminUser(
        id: 'u-dewi',
        name: 'Dewi Utami',
        email: 'dewi@email.com',
        kind: AccountKind.mitra,
      ),
      AdminUser(
        id: 'u-dimas',
        name: 'Dimas Putra',
        email: 'dimas@email.com',
        kind: AccountKind.mitra,
      ),
    ]);
    _seedRestricted = _users.where((u) => u.restricted).length;

    _infos.addAll(const [
      InfoItem(
        id: 'i1',
        title: 'Panduan Menjadi Mitra',
        type: 'Panduan',
        audience: 'Mitra',
        body: '1. Lengkapi data usaha dan titik lokasi.\n'
            '2. Unggah foto tempat usaha yang jelas.\n'
            '3. Ajukan verifikasi dan tunggu hasil peninjauan admin.',
      ),
      InfoItem(
        id: 'i2',
        title: 'Tips Foto Usaha',
        type: 'Artikel',
        audience: 'Mitra',
        body: 'Gunakan cahaya alami, tampilkan produk dari dekat, dan hindari '
            'foto yang buram.',
      ),
      InfoItem(
        id: 'i3',
        title: 'Pengumuman Pemeliharaan',
        type: 'Pengumuman',
        audience: 'Semua',
        body: 'Lalang akan menjalani pemeliharaan singkat pada hari Minggu '
            'pukul 01.00–03.00 WITA.',
      ),
      InfoItem(
        id: 'i4',
        title: 'Kebijakan Privasi',
        type: 'Kebijakan',
        audience: 'Semua',
        body: 'Ringkasan cara Lalang mengumpulkan dan melindungi data kamu.',
        published: true,
      ),
      InfoItem(
        id: 'i5',
        title: 'Pusat Bantuan',
        type: 'Bantuan',
        audience: 'Semua',
        body: 'Pertanyaan umum dan kontak admin Lalang.',
        published: true,
      ),
    ]);

    _categories.addAll(const [
      CategoryItem(id: 'c1', name: 'Sembako', group: 'Toko'),
      CategoryItem(id: 'c2', name: 'Kopi', group: 'UMKM'),
      CategoryItem(id: 'c3', name: 'Laundry', group: 'Jasa'),
      CategoryItem(id: 'c4', name: 'Jajanan Sehat', group: 'UMKM'),
      CategoryItem(id: 'c5', name: 'Sol Sepatu', group: 'Jasa'),
      CategoryItem(id: 'c6', name: 'Servis Elektronik', group: 'Jasa'),
      CategoryItem(id: 'c7', name: 'Warung Makan', group: 'UMKM'),
      CategoryItem(id: 'c8', name: 'Salon & Barbershop', group: 'Jasa'),
    ]);

    _activity.addAll([
      ActivityEntry(
        DateTime(2026, 11, 21, 9, 45),
        'Panduan Menjadi Mitra disimpan sebagai draf.',
      ),
      ActivityEntry(
        DateTime(2026, 11, 21, 9, 20),
        'Kategori usaha diperbarui. Semua perubahan tercatat.',
      ),
    ]);
  }

  // ------------------------------------------------------------- muat & kirim

  bool _loaded = false;
  bool _loading = false;
  bool _busy = false;
  String? _error;
  int _epoch = 0;

  /// `true` setelah data pertama kali berhasil dimuat.
  bool get loaded => _loaded;
  bool get working => _loading || _busy;
  String? get error => _error;

  Future<void> load() async {
    final epoch = ++_epoch;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      late List<LapakSubmission> submissions;
      await Future.wait([
        AdminRepository.submissions().then((v) => submissions = v),
      ]);
      if (epoch != _epoch) return; // akun berganti atau ada muatan lebih baru
      _submissions = submissions;
      _loaded = true;
    } catch (e) {
      if (epoch != _epoch) return;
      _error = AuthService.messageFor(e);
    }
    _loading = false;
    notifyListeners();
  }

  /// Menjalankan satu tindakan di server lalu memuat ulang. Mengembalikan
  /// `null` jika berhasil, atau pesan kesalahan.
  Future<String?> _run(Future<void> Function() action) async {
    if (_busy) return 'Tunggu, perubahan sebelumnya masih disimpan.';
    _busy = true;
    notifyListeners();
    try {
      await action();
      await load();
      return null;
    } catch (e) {
      return AuthService.messageFor(e);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Dipanggil saat berganti akun: data admin tidak boleh tertinggal.
  void reset() {
    _epoch++;
    _submissions = const [];
    _loaded = false;
    _loading = false;
    _error = null;
    _focusSubmissionId = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- aktivitas

  List<ActivityEntry> get activity => List.unmodifiable(_activity);

  /// Mencatat ekspor data (jejak audit) dan menyegarkan tampilan.
  void recordExport(String text) {
    log(text);
    notifyListeners();
  }

  void log(String text) {
    _activity.insert(0, ActivityEntry(DateTime.now(), text));
    if (_activity.length > 30) _activity.removeLast();
  }

  // --------------------------------------------------------------- verifikasi

  List<LapakSubmission> submissionsBy(SubmissionStatus status) {
    final list = _submissions.where((s) => s.status == status).toList();
    list.sort((a, b) => b.sortKey.compareTo(a.sortKey));
    return list;
  }

  int count(SubmissionStatus status) => submissionsBy(status).length;

  int get pendingCount => count(SubmissionStatus.pending);
  int get approvedCount => count(SubmissionStatus.approved);
  int get rejectedCount => count(SubmissionStatus.rejected);
  int get totalLapak => pendingCount + approvedCount + rejectedCount;

  List<LapakSubmission> get allSubmissions {
    final list = [..._submissions];
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  // ------------------------------------------------------------ tren mingguan

  /// Jumlah minggu riwayat yang tersedia (minggu ini = 0).
  static const int historyWeeks = 12;

  /// Minggu terbaru (Minggu–Sabtu): 15–21 November 2026 (data contoh).
  static final DateTime _latestWeekStart = DateTime(2026, 11, 15);

  static const Map<TrendMetric, List<int>> _latestWeek = {
    TrendMetric.approved: [8, 12, 9, 15, 11, 14, 10], // 79
    TrendMetric.submitted: [10, 15, 11, 20, 14, 18, 13],
    TrendMetric.rejected: [1, 2, 1, 3, 2, 2, 1],
    TrendMetric.newUsers: [14, 22, 18, 26, 20, 24, 17],
    TrendMetric.reports: [1, 2, 1, 3, 2, 1, 2],
  };

  /// Hari Minggu pembuka minggu ke-[offset] (0 = minggu ini).
  DateTime weekStart(int offset) => DateTime(
        _latestWeekStart.year,
        _latestWeekStart.month,
        _latestWeekStart.day - 7 * offset,
      );

  /// Nilai harian (Min–Sab) satu minggu. Minggu ini ikut berubah saat admin
  /// memutuskan pengajuan; minggu lalu berupa data contoh yang tetap.
  /// TODO: implement backend — hitung dari tabel pengajuan/pengguna/laporan.
  List<int> weekValues(TrendMetric metric, int offset) {
    final base = _latestWeek[metric]!;
    if (offset <= 0) {
      return [...base];
    }
    final rng = math.Random(metric.index * 1000 + offset * 17 + 3);
    final trend = (1 - 0.025 * offset).clamp(0.45, 1.0);
    return [
      for (final v in base)
        math.max(0, (v * trend * (0.7 + rng.nextDouble() * 0.6)).round()),
    ];
  }

  int weekTotal(TrendMetric metric, int offset) =>
      weekValues(metric, offset).fold<int>(0, (sum, v) => sum + v);

  Future<String?> decide(String id, {required bool approve, String note = ''}) =>
      _run(() => AdminRepository.decideLapak(id, approve, note.trim()));

  /// Minta layar Verifikasi memilih pengajuan tertentu (dari Beranda).
  void focusSubmission(String id) {
    _focusSubmissionId = id;
    notifyListeners();
  }

  String? takeFocus() {
    final id = _focusSubmissionId;
    _focusSubmissionId = null;
    return id;
  }

  // ----------------------------------------------------------------- moderasi

  List<ContentReport> openReports({ReportKind? kind}) {
    final list = _reports
        .where((r) =>
            r.status == ReportStatus.open && (kind == null || r.kind == kind))
        .toList();
    list.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
    return list;
  }

  int openCount({ReportKind? kind}) => openReports(kind: kind).length;

  /// Semua laporan (terbuka maupun sudah diputuskan), terbaru di atas.
  List<ContentReport> get allReports {
    final list = [..._reports];
    list.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
    return list;
  }

  /// Laporan baru dari pelanggan masuk ke antrean Moderasi.
  /// `false` jika konten yang sama sudah pernah dilaporkan ([dedupeKey]).
  /// TODO: implement backend — simpan di server, satu laporan per akun.
  bool submitReport({
    required ReportKind kind,
    required String targetName,
    required String reasonTitle,
    String? reasonNote,
    required String contentTitle,
    required String contentBody,
    required DateTime publishedAt,
    required String dedupeKey,
    String? newsId,
  }) {
    if (!_reportedKeys.add(dedupeKey)) return false;

    final note = reasonNote?.trim();
    _reports.add(
      ContentReport(
        id: 'RP-${(++_reportSeq).toString().padLeft(3, '0')}',
        kind: kind,
        targetName: targetName,
        reasonTitle: reasonTitle,
        reasonQuote: (note == null || note.isEmpty)
            ? 'Tidak ada keterangan tambahan dari pelapor.'
            : note,
        reportedAt: DateTime.now(),
        contentTitle: contentTitle,
        contentBody: contentBody,
        publishedAt: publishedAt,
        newsId: newsId,
      ),
    );
    notifyListeners();
    return true;
  }

  void resolveReport(String id, {required bool hide, String? note}) {
    final i = _reports.indexWhere((r) => r.id == id);
    if (i == -1 || _reports[i].status != ReportStatus.open) return;

    final r = _reports[i];
    final trimmed = note?.trim();
    _reports[i] = r.copyWith(
      status: hide ? ReportStatus.hidden : ReportStatus.kept,
      decisionNote: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    );
    if (hide && r.newsId != null) NewsStore.instance.hide(r.newsId!);

    log(hide
        ? '${r.kindLabel} ${r.targetName} disembunyikan (${r.id}).'
        : 'Laporan ${r.id} ditinjau, konten dipertahankan.');
    notifyListeners();
  }

  // ----------------------------------------------------------------- pengguna

  List<AdminUser> get users => List.unmodifiable(_users);

  int get totalCustomers => _baseCustomers - _deletedCustomers;
  int get totalMitra => _baseMitra - _deletedMitra;
  int get totalUsers => totalCustomers + totalMitra;

  int get restrictedCount =>
      _baseRestricted +
      (_users.where((u) => u.restricted).length - _seedRestricted);

  int get activeCount => totalUsers - restrictedCount;

  List<LapakSubmission> lapaksOf(AdminUser user) {
    final list = _submissions.where((s) => s.ownerName == user.name).toList();
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  /// Menghapus akun beserta lapaknya secara PERMANEN (tidak bisa diurungkan).
  /// TODO: implement backend — panggil RPC `admin_delete_user(p_user, p_reason)`.
  bool deleteUser(String id) {
    final i = _users.indexWhere((u) => u.id == id);
    if (i == -1) return false;

    final u = _users[i];
    _users.removeAt(i);
    _submissions.removeWhere((s) => s.ownerName == u.name);
    if (u.kind == AccountKind.mitra) {
      _deletedMitra++;
    } else {
      _deletedCustomers++;
    }
    log('Akun ${u.name} (${u.kindLabel.toLowerCase()}) dihapus permanen.');
    notifyListeners();
    return true;
  }

  void setRestricted(String id, {required bool restricted, String? reason}) {
    final i = _users.indexWhere((u) => u.id == id);
    if (i == -1) return;
    final u = _users[i];
    _users[i] = u.copyWith(
      restricted: restricted,
      restrictionReason: reason?.trim(),
    );
    log(restricted
        ? 'Akun ${u.name} dibatasi.'
        : 'Akses akun ${u.name} dipulihkan.');
    notifyListeners();
  }

  // ----------------------------------------------------------------- informasi

  List<InfoItem> get infos => List.unmodifiable(_infos);

  int get draftCount => _infos.where((i) => !i.published).length;
  int get publishedCount => _infos.where((i) => i.published).length;

  /// Simpan sebagai draf, atau terbitkan. Mengembalikan item yang tersimpan.
  InfoItem saveInfo({
    String? id,
    required String title,
    required String type,
    required String audience,
    required String body,
    required bool publish,
  }) {
    final item = InfoItem(
      id: id ?? 'i${++_seq}',
      title: title.trim(),
      type: type,
      audience: audience,
      body: body.trim(),
      published: publish,
    );
    final i = _infos.indexWhere((e) => e.id == item.id);
    if (i == -1) {
      _infos.insert(0, item);
    } else {
      _infos[i] = item;
    }
    log(publish
        ? '${item.title} diterbitkan.'
        : '${item.title} disimpan sebagai draf.');
    notifyListeners();
    return item;
  }

  /// Menghapus informasi. Mengembalikan (informasi, posisi) agar bisa
  /// diurungkan, atau `null` jika id tidak ditemukan.
  (InfoItem, int)? deleteInfo(String id) {
    final i = _infos.indexWhere((e) => e.id == id);
    if (i == -1) return null;
    final removed = _infos.removeAt(i);
    log('Informasi ${removed.title} dihapus.');
    notifyListeners();
    return (removed, i);
  }

  void restoreInfo(InfoItem item, int index) {
    if (_infos.any((e) => e.id == item.id)) return;
    _infos.insert(index.clamp(0, _infos.length).toInt(), item);
    log('Informasi ${item.title} dikembalikan.');
    notifyListeners();
  }

  // ----------------------------------------------------------------- kategori

  List<CategoryItem> get categories => List.unmodifiable(_categories);

  int get activeCategoryCount => _categories.where((c) => c.active).length;

  bool _nameTaken(String name, {String? exceptId}) => _categories.any(
        (c) =>
            c.id != exceptId && c.name.toLowerCase() == name.trim().toLowerCase(),
      );

  /// `false` jika nama kosong atau sudah ada.
  bool addCategory(String name, String group) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || _nameTaken(trimmed)) return false;
    _categories.add(
      CategoryItem(id: 'c${++_seq}', name: trimmed, group: group),
    );
    log('Kategori usaha diperbarui. Semua perubahan tercatat.');
    notifyListeners();
    return true;
  }

  /// `false` jika nama kosong atau sudah dipakai kategori lain.
  bool editCategory(String id, String name, String group) {
    final trimmed = name.trim();
    final i = _categories.indexWhere((c) => c.id == id);
    if (i == -1 || trimmed.isEmpty || _nameTaken(trimmed, exceptId: id)) {
      return false;
    }
    _categories[i] = _categories[i].copyWith(name: trimmed, group: group);
    log('Kategori usaha diperbarui. Semua perubahan tercatat.');
    notifyListeners();
    return true;
  }

  /// Menghapus kategori. Mengembalikan (kategori, posisi) agar bisa diurungkan,
  /// atau `null` jika id tidak ditemukan.
  (CategoryItem, int)? deleteCategory(String id) {
    final i = _categories.indexWhere((c) => c.id == id);
    if (i == -1) return null;
    final removed = _categories.removeAt(i);
    log('Kategori ${removed.name} dihapus.');
    notifyListeners();
    return (removed, i);
  }

  /// Mengembalikan kategori yang baru dihapus ke posisi semula.
  void restoreCategory(CategoryItem item, int index) {
    if (_categories.any((c) => c.id == item.id)) return;
    _categories.insert(index.clamp(0, _categories.length).toInt(), item);
    log('Kategori ${item.name} dikembalikan.');
    notifyListeners();
  }

  void toggleCategory(String id) {
    final i = _categories.indexWhere((c) => c.id == id);
    if (i == -1) return;
    _categories[i] = _categories[i].copyWith(active: !_categories[i].active);
    log('Kategori usaha diperbarui. Semua perubahan tercatat.');
    notifyListeners();
  }
}
