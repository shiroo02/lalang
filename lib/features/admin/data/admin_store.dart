import 'package:flutter/foundation.dart';

import '../../../core/backend/auth_service.dart';
import '../../customer/data/category_store.dart';
import 'admin_models.dart';
import 'admin_repository.dart';

/// Salinan data admin dari server untuk tampilan. Setiap tindakan dikirim ke
/// server, lalu semua data dimuat ulang agar angka-angkanya selalu cocok.
class AdminStore extends ChangeNotifier {
  /// Dipakai lewat [instance]; tes mengisi datanya sendiri.
  AdminStore({
    List<LapakSubmission> submissions = const [],
    List<ContentReport> reports = const [],
    List<AdminUser> users = const [],
    List<InfoItem> infos = const [],
    List<CategoryItem> categories = const [],
    List<ActivityEntry> activity = const [],
    Map<String, int> stats = const {},
    Map<TrendMetric, List<int>> trends = const {},
    DateTime? today,
  })  : _submissions = submissions,
        _reports = reports,
        _users = users,
        _infos = infos,
        _categories = categories,
        _activity = activity,
        _stats = stats,
        _trends = trends,
        _today = today ?? _witaToday();

  /// Bisa diganti agar tes dapat mengisi layar dengan datanya sendiri.
  static AdminStore instance = AdminStore();

  static const List<String> infoTypes = [
    'Panduan', 'Artikel', 'Pengumuman', 'Kebijakan', 'Bantuan',
  ];
  static const List<String> audiences = ['Semua', 'Pelanggan', 'Mitra'];
  static const List<String> categoryGroups = ['Toko', 'UMKM', 'Jasa'];

  List<LapakSubmission> _submissions;
  List<ContentReport> _reports;
  List<AdminUser> _users;
  List<InfoItem> _infos;
  List<CategoryItem> _categories;
  List<ActivityEntry> _activity;
  Map<String, int> _stats;
  Map<TrendMetric, List<int>> _trends;
  DateTime _today;

  String? _focusSubmissionId;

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
      late List<ContentReport> reports;
      late List<AdminUser> users;
      late List<InfoItem> infos;
      late List<CategoryItem> categories;
      late List<ActivityEntry> activity;
      late Map<String, int> stats;
      final trends = <TrendMetric, List<int>>{};
      final today = _witaToday();
      final from = _weekStart(today, historyWeeks - 1);
      final to = from.add(const Duration(days: historyWeeks * 7 - 1));
      await Future.wait([
        AdminRepository.submissions().then((v) => submissions = v),
        AdminRepository.reports().then((v) => reports = v),
        AdminRepository.users().then((v) => users = v),
        AdminRepository.infos().then((v) => infos = v),
        AdminRepository.categories().then((v) => categories = v),
        AdminRepository.activity().then((v) => activity = v),
        AdminRepository.dashboard().then((v) => stats = v),
        for (final m in TrendMetric.values)
          AdminRepository.trend(m, from, to).then((v) => trends[m] = v),
      ]);
      if (epoch != _epoch) return; // akun berganti atau ada muatan lebih baru
      _submissions = submissions;
      _reports = reports;
      _users = users;
      _infos = infos;
      _categories = categories;
      _activity = activity;
      _stats = stats;
      _trends = trends;
      _today = today;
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
    _reports = const [];
    _users = const [];
    _infos = const [];
    _categories = const [];
    _activity = const [];
    _stats = const {};
    _trends = const {};
    _loaded = false;
    _loading = false;
    _error = null;
    _focusSubmissionId = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- aktivitas

  List<ActivityEntry> get activity => List.unmodifiable(_activity);

  /// Mencatat ekspor (jejak audit) lalu memuat data terbaru untuk diekspor.
  Future<String?> logExport(String format) async =>
      await _run(() => AdminRepository.logExport(format)) ?? _error;

  /// Angka dari `admin_dashboard`, tidak terpengaruh batas panjang daftar.
  int _stat(String key) => _stats[key] ?? 0;

  // --------------------------------------------------------------- verifikasi

  List<LapakSubmission> submissionsBy(SubmissionStatus status) {
    final list = _submissions.where((s) => s.status == status).toList();
    list.sort((a, b) => b.sortKey.compareTo(a.sortKey));
    return list;
  }

  int count(SubmissionStatus status) => _stat('lapak_${status.name}');

  int get pendingCount => count(SubmissionStatus.pending);
  int get approvedCount => count(SubmissionStatus.approved);
  int get rejectedCount => count(SubmissionStatus.rejected);
  int get totalLapak => _stat('lapak_total');

  List<LapakSubmission> get allSubmissions {
    final list = [..._submissions];
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  // ------------------------------------------------------------ tren mingguan

  /// Jumlah minggu riwayat yang tersedia (minggu ini = 0).
  static const int historyWeeks = 12;

  /// Tanggal hari ini di WITA (UTC+8), sama dengan hitungan hari di server.
  static DateTime _witaToday() {
    final t = DateTime.now().toUtc().add(const Duration(hours: 8));
    return DateTime.utc(t.year, t.month, t.day);
  }

  static DateTime _weekStart(DateTime today, int offset) =>
      DateTime.utc(today.year, today.month,
          today.day - today.weekday % 7 - 7 * offset);

  /// Hari Minggu pembuka minggu ke-[offset] (0 = minggu ini).
  DateTime weekStart(int offset) => _weekStart(_today, offset);

  /// Posisi hari ini pada minggu Min–Sab (0–6).
  int get todayIndex => _today.weekday % 7;

  /// Nilai harian (Min–Sab) satu minggu.
  List<int> weekValues(TrendMetric metric, int offset) {
    final daily = _trends[metric];
    if (daily == null || daily.length != historyWeeks * 7) {
      return List.filled(7, 0);
    }
    final start = (historyWeeks - 1 - offset) * 7;
    return daily.sublist(start, start + 7);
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

  int openCount({ReportKind? kind}) =>
      _stat(kind == null ? 'reports_open' : 'reports_open_${kind.name}');

  /// Semua laporan (terbuka maupun sudah diputuskan), terbaru di atas.
  List<ContentReport> get allReports {
    final list = [..._reports];
    list.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
    return list;
  }

  Future<String?> resolveReport(String id,
          {required bool hide, String note = ''}) =>
      _run(() => AdminRepository.resolveReport(id, hide, note.trim()));

  // ----------------------------------------------------------------- pengguna

  List<AdminUser> get users => List.unmodifiable(_users);

  int get totalCustomers => _stat('customers');
  int get totalMitra => _stat('mitra');
  int get totalUsers => totalCustomers + totalMitra;
  int get restrictedCount => _stat('restricted');

  int get activeCount => totalUsers - restrictedCount;

  List<LapakSubmission> lapaksOf(AdminUser user) {
    final list = _submissions.where((s) => s.ownerId == user.id).toList();
    list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return list;
  }

  /// Menghapus akun beserta lapaknya secara PERMANEN (tidak bisa diurungkan).
  Future<String?> deleteUser(String id, String reason) =>
      _run(() => AdminRepository.deleteUser(id, reason.trim()));

  /// Dipanggil setelah [deleteUser] berhasil. `null` = semua foto terhapus.
  Future<String?> deleteUserPhotos(String id) async {
    try {
      await AdminRepository.deleteUserPhotos(id);
      return null;
    } catch (e) {
      return AuthService.messageFor(e);
    }
  }

  Future<String?> setRestricted(String id,
          {required bool restricted, String reason = ''}) =>
      _run(() => AdminRepository.setRestricted(id, restricted, reason.trim()));

  // ----------------------------------------------------------------- informasi

  List<InfoItem> get infos => List.unmodifiable(_infos);

  int get draftCount => _stat('info_draft');
  int get publishedCount => _stat('info_published');

  /// Menyimpan draf atau menerbitkan. Mengembalikan (kesalahan, id tersimpan).
  Future<(String?, String)> saveInfo(InfoItem item) async {
    var id = item.id;
    final error =
        await _run(() async => id = await AdminRepository.saveInfo(item));
    return (error, id);
  }

  /// Menghapus informasi/kategori. Mengembalikan (kesalahan, baris terhapus)
  /// agar bisa diurungkan dengan [restoreRow].
  Future<(String?, Map<String, dynamic>?)> deleteRow(
      String table, String id) async {
    Map<String, dynamic>? row;
    final error = await _run(() async {
      row = await AdminRepository.deleteRow(table, id);
      _refreshCategories();
    });
    return (error, row);
  }

  Future<String?> restoreRow(String table, Map<String, dynamic> row) =>
      _run(() async {
        await AdminRepository.restoreRow(table, row);
        _refreshCategories();
      });

  // ----------------------------------------------------------------- kategori

  List<CategoryItem> get categories => List.unmodifiable(_categories);

  int get activeCategoryCount => _stat('categories_active');

  /// Pilihan kategori di sisi pelanggan ikut memakai data terbaru.
  void _refreshCategories() => CategoryStore.instance.load(force: true);

  static String? _nameError(String name) =>
      name.length < 2 || name.length > 40 ? 'Nama kategori 2–40 huruf.' : null;

  Future<String?> addCategory(String name, String group) async {
    final trimmed = name.trim();
    final last = _categories.fold(
        0, (max, c) => c.sortOrder > max ? c.sortOrder : max);
    return _nameError(trimmed) ??
        await _saveCategory(null, {
          'name': trimmed,
          'grp': group.toLowerCase(),
          'sort_order': last + 1,
        });
  }

  Future<String?> editCategory(String id, String name, String group) async {
    final trimmed = name.trim();
    return _nameError(trimmed) ??
        await _saveCategory(
            id, {'name': trimmed, 'grp': group.toLowerCase()});
  }

  Future<String?> toggleCategory(CategoryItem c) =>
      _saveCategory(c.id, {'active': !c.active});

  Future<String?> _saveCategory(String? id, Map<String, dynamic> values) =>
      _run(() async {
        await AdminRepository.saveCategory(id, values);
        _refreshCategories();
      });

  Future<String?> setCategoryIcon(CategoryItem c, Uint8List png) =>
      _run(() async {
        await AdminRepository.setCategoryIcon(c, png);
        _refreshCategories();
      });
}
