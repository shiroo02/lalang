import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../news/data/news_store.dart';
import 'admin_models.dart';

/// Data & tindakan admin (di memori, DATA CONTOH).
/// TODO: implement backend — semua data & keputusan admin dari/ke Supabase,
/// dengan hak akses khusus admin (Row Level Security) dan riwayat audit.
class AdminStore extends ChangeNotifier {
  AdminStore._() {
    _seed();
  }

  static final AdminStore instance = AdminStore._();

  // Jumlah yang tidak ditampilkan satu per satu (data contoh).
  static const int otherPending = 0;
  static const int otherApproved = 292;
  static const int otherRejected = 0;
  static const int _baseCustomers = 1062;
  static const int _baseMitra = 186;
  static const int _baseRestricted = 8;

  static const List<String> infoTypes = [
    'Panduan', 'Artikel', 'Pengumuman', 'Kebijakan', 'Bantuan',
  ];
  static const List<String> audiences = ['Semua', 'Pelanggan', 'Mitra'];
  static const List<String> categoryGroups = ['Toko', 'UMKM', 'Jasa'];

  final List<LapakSubmission> _submissions = [];
  final List<ContentReport> _reports = [];
  final List<AdminUser> _users = [];
  final List<InfoItem> _infos = [];
  final List<CategoryItem> _categories = [];
  final List<ActivityEntry> _activity = [];

  int _approvedThisSession = 0;
  int _deletedCustomers = 0;
  int _deletedMitra = 0;
  int _rejectedThisSession = 0;
  int _seedRestricted = 0;
  int _seq = 100;
  int _reportSeq = 71;
  final Set<String> _reportedKeys = {};
  String? _focusSubmissionId;

  void _seed() {
    DateTime d(int day, int h, int m) => DateTime(2026, 11, day, h, m);

    LapakSubmission sub(
      String id,
      String name,
      String owner,
      String category,
      String type,
      bool roaming,
      String wa,
      String address,
      DateTime submitted, {
      SubmissionStatus status = SubmissionStatus.pending,
      bool open = false,
      String? note,
      DateTime? decided,
      String? photo,
    }) =>
        LapakSubmission(
          id: id,
          name: name,
          ownerName: owner,
          categoryLabel: category,
          typeLabel: type,
          isRoaming: roaming,
          whatsapp: wa,
          address: address,
          submittedAt: submitted,
          photoAsset: photo,
          status: status,
          isOpen: open,
          note: note,
          decidedAt: decided,
        );

    _submissions.addAll([
      sub('LP-0329', 'Toko Kelontong Bu Rina', 'Rina Wati', 'Toko kebutuhan harian', 'Toko', false, '0812 3456 7810', 'Jl. Sekeloa No. 18, Coblong, Bandung', d(21, 8, 40), photo: 'assets/images/umkm/toko_kelontong.jpg'),
      sub('LP-0328', 'Laundry Cerah', 'Dewi Utami', 'Laundry kiloan & satuan', 'Jasa', false, '0813 2211 4590', 'Jl. Cigadung Raya No. 7, Cibeunying Kaler, Bandung', d(21, 8, 10)),
      sub('LP-0327', 'Servis Elektronik Dimas', 'Dimas Putra', 'Servis elektronik & peralatan rumah', 'Jasa', true, '0857 6612 3041', 'Berkeliling area Coblong dan Dago, Bandung', d(20, 16, 25)),
      sub('LP-0326', 'Warung Nasi Bu Tini', 'Tini Marlina', 'Warung makan', 'UMKM', false, '0812 8890 1122', 'Jl. Cihampelas No. 21, Coblong, Bandung', d(20, 14, 5)),
      sub('LP-0325', 'Bengkel Motor Pak Agus', 'Agus Hendra', 'Bengkel motor', 'Jasa', false, '0813 5567 2201', 'Jl. Cisitu Lama No. 9, Coblong, Bandung', d(20, 10, 30)),
      sub('LP-0324', 'Bakso Keliling Pak Joko', 'Joko Susilo', 'Bakso & mie ayam', 'UMKM', true, '0857 4410 7788', 'Berkeliling area Dago, Bandung', d(19, 17, 45)),
      sub('LP-0323', 'Salon Cantik Rani', 'Rani Oktaviani', 'Salon & kecantikan', 'Jasa', false, '0821 3344 5566', 'Jl. Tubagus Ismail No. 14, Coblong, Bandung', d(19, 13, 15)),
      sub('LP-0321', 'Toko Roti Hangat', 'Sari Wulandari', 'Roti & kue', 'UMKM', false, '0819 1020 3040', 'Jl. Dipatiukur No. 33, Coblong, Bandung', d(18, 16, 20)),
      sub('LP-0320', 'Tambal Ban & Servis Sepeda Dedi', 'Dedi Kurniawan', 'Tambal ban & servis sepeda', 'Jasa', true, '0852 7788 9900', 'Berkeliling area Cibeunying, Bandung', d(18, 9, 50)),
      sub('LP-0318', 'Warung Jamu Herbal Sehat', 'Lina Marlina', 'Jamu & herbal', 'UMKM', false, '0878 2233 4455', 'Jl. Cimandiri No. 5, Bandung', d(17, 15, 30)),
      sub('LP-0317', 'Fotokopi & ATK Cepat', 'Hendra Gunawan', 'Fotokopi & alat tulis', 'Toko', false, '0811 9988 7766', 'Jl. Ganesha No. 10, Coblong, Bandung', d(16, 11, 40)),
      sub('LP-0315', 'Pangkas Rambut Keliling Ujang', 'Ujang Saepudin', 'Pangkas rambut', 'Jasa', true, '0856 6677 8899', 'Berkeliling area Lebak Gede, Bandung', d(15, 8, 20)),
      sub('LP-0319', 'Toko Sembako Bu Sari', 'Ranif Selamat', 'Toko kebutuhan harian', 'Toko', false, '0812 3456 7890', 'Jl. Dago Asri No. 3, Coblong, Bandung', d(19, 10, 15),
          status: SubmissionStatus.approved, open: true, decided: d(19, 14, 5)),
      sub('LP-0316', 'Kopi Street', 'Mira Sari', 'Kedai kopi', 'UMKM', false, '0821 7788 1020', 'Jl. Ir. H. Juanda No. 40, Coblong, Bandung', d(18, 9, 30),
          status: SubmissionStatus.approved, open: true, decided: d(18, 13, 20)),
      sub('LP-0314', 'Warung Kopi Pagi', 'Lia Anggraini', 'Kedai kopi', 'UMKM', false, '0812 4455 6677', 'Jl. Cisitu Baru No. 12, Coblong, Bandung', d(16, 9, 0),
          status: SubmissionStatus.approved, open: true, decided: d(17, 10, 30)),
      sub('LP-0313', 'Laundry Express Dago', 'Budi Santoso', 'Laundry kiloan', 'Jasa', false, '0813 7788 9900', 'Jl. Dago No. 150, Coblong, Bandung', d(15, 13, 20),
          status: SubmissionStatus.approved, open: true, decided: d(16, 9, 45)),
      sub('LP-0312', 'Toko Sembako Barokah', 'Hj. Nurhayati', 'Toko kebutuhan harian', 'Toko', false, '0821 1122 3344', 'Jl. Sekeloa Tengah No. 4, Coblong, Bandung', d(15, 8, 10),
          status: SubmissionStatus.approved, open: false, decided: d(15, 15, 0)),
      sub('LP-0310', 'Servis HP Cepat', 'Rafi Maulana', 'Servis elektronik', 'Jasa', true, '0857 3322 1100', 'Berkeliling area Dipatiukur, Bandung', d(14, 14, 30),
          status: SubmissionStatus.approved, open: true, decided: d(15, 9, 10)),
      sub('LP-0309', 'Martabak Manis Bang Udin', 'Udin Sahrudin', 'Jajanan malam', 'UMKM', true, '0852 9988 7766', 'Berkeliling area Cihampelas, Bandung', d(13, 16, 0),
          status: SubmissionStatus.approved, open: false, decided: d(14, 10, 20)),
      sub('LP-0308', 'Sol Sepatu Pak Dadang', 'Dadang Suherman', 'Sol & servis sepatu', 'Jasa', false, '0813 6655 4433', 'Jl. Tamansari No. 27, Bandung', d(13, 9, 40),
          status: SubmissionStatus.approved, open: true, decided: d(14, 8, 15)),
      sub('LP-0307', 'Toko Buah Segar', 'Yuni Astuti', 'Buah & sayur', 'Toko', false, '0878 1234 5566', 'Jl. Cikutra No. 61, Bandung', d(12, 11, 10),
          status: SubmissionStatus.approved, open: true, decided: d(13, 9, 30)),
      sub('LP-0306', 'Es Teh Solo Coblong', 'Rendi Pratama', 'Minuman', 'UMKM', false, '0819 5544 3322', 'Jl. Cisitu Lama No. 30, Coblong, Bandung', d(11, 15, 45),
          status: SubmissionStatus.approved, open: false, decided: d(12, 10, 0)),
      sub('LP-0322', 'Jasa Servis AC Bu Sari', 'Ranif Selamat', 'Servis AC & pendingin', 'Jasa', true, '0812 3456 7890', 'Berkeliling area Coblong, Bandung', d(19, 11, 0),
          status: SubmissionStatus.rejected, note: 'Foto tempat usaha kurang jelas atau tidak sesuai.', decided: d(19, 15, 40)),
      sub('LP-0311', 'Toko Mebel Jaya', 'Agus Salim', 'Mebel & perabot', 'Toko', false, '0856 1234 9087', 'Jl. Setiabudi No. 112, Bandung', d(17, 13, 10),
          status: SubmissionStatus.rejected, note: 'Alamat tidak sesuai dengan titik lokasi.', decided: d(17, 16, 0)),
      sub('LP-0305', 'Toko Elektronik Sinar', 'Hadi Wijaya', 'Elektronik', 'Toko', false, '0811 2233 4455', 'Jl. Cikapundung Barat No. 8, Bandung', d(16, 10, 0),
          status: SubmissionStatus.rejected, note: 'Foto tidak menampilkan tempat usaha.', decided: d(16, 14, 30)),
      sub('LP-0304', 'Servis Kulkas Pak Amir', 'Amir Hamzah', 'Servis kulkas', 'Jasa', true, '0812 9900 1122', 'Berkeliling area Cicaheum, Bandung', d(15, 16, 20),
          status: SubmissionStatus.rejected, note: 'Nomor WhatsApp tidak aktif.', decided: d(16, 9, 15)),
      sub('LP-0303', 'Warung Gorengan Bu Iin', 'Iin Indrawati', 'Gorengan', 'UMKM', false, '0813 4400 5566', 'Jl. Cigadung No. 3, Bandung', d(14, 9, 30),
          status: SubmissionStatus.rejected, note: 'Alamat tidak lengkap.', decided: d(15, 10, 40)),
      sub('LP-0302', 'Les Privat Nadya', 'Nadya Putri', 'Les privat', 'Jasa', false, '0821 8877 6655', 'Jl. Dipatiukur No. 77, Bandung', d(13, 13, 0),
          status: SubmissionStatus.rejected, note: 'Kategori tidak sesuai dengan kegiatan usaha.', decided: d(14, 9, 0)),
      sub('LP-0301', 'Toko Kain Murah Meriah', 'Siti Nurjanah', 'Kain & tekstil', 'Toko', false, '0857 1100 2233', 'Jl. Otista No. 90, Bandung', d(13, 8, 40),
          status: SubmissionStatus.rejected, note: 'Foto buram dan tidak jelas.', decided: d(13, 15, 10)),
      sub('LP-0300', 'Ojek Antar Jemput Rudi', 'Rudi Hartono', 'Antar jemput', 'Jasa', true, '0852 3344 5566', 'Berkeliling area Dago, Bandung', d(12, 14, 10),
          status: SubmissionStatus.rejected, note: 'Identitas pemilik tidak dapat diverifikasi.', decided: d(13, 9, 50)),
      sub('LP-0299', 'Kios Pulsa Cepat', 'Ardi Nugraha', 'Pulsa & paket data', 'Toko', false, '0878 9900 1122', 'Jl. Sukajadi No. 15, Bandung', d(12, 9, 20),
          status: SubmissionStatus.rejected, note: 'Alamat tidak sesuai dengan titik lokasi.', decided: d(12, 16, 30)),
      sub('LP-0298', 'Warung Seblak Teh Neng', 'Neneng Rohaeni', 'Seblak & jajanan', 'UMKM', false, '0819 6677 8899', 'Jl. Cisitu Indah No. 6, Bandung', d(11, 11, 30),
          status: SubmissionStatus.rejected, note: 'Foto tempat usaha tidak sesuai.', decided: d(12, 9, 0)),
      sub('LP-0297', 'Cuci Motor Bersih', 'Yoga Permana', 'Cuci motor', 'Jasa', false, '0813 2200 3311', 'Jl. Pasteur No. 120, Bandung', d(11, 8, 0),
          status: SubmissionStatus.rejected, note: 'Titik lokasi berada di luar wilayah layanan.', decided: d(11, 14, 20)),
      sub('LP-0296', 'Toko Pakaian Anak Ceria', 'Ratna Dewi', 'Pakaian anak', 'Toko', false, '0821 5566 7788', 'Jl. Pasirkaliki No. 44, Bandung', d(10, 15, 10),
          status: SubmissionStatus.rejected, note: 'Nomor WhatsApp tidak valid.', decided: d(11, 9, 40)),
      sub('LP-0295', 'Servis Printer Kilat', 'Faisal Rahman', 'Servis printer', 'Jasa', true, '0857 7788 9911', 'Berkeliling area Antapani, Bandung', d(10, 10, 0),
          status: SubmissionStatus.rejected, note: 'Data usaha duplikat dengan lapak lain.', decided: d(10, 16, 0)),
      sub('LP-0294', 'Kedai Jus Bang Ujo', 'Ujo Sutarjo', 'Jus buah', 'UMKM', false, '0812 1357 2468', 'Jl. Kebon Jati No. 19, Bandung', d(10, 8, 30),
          status: SubmissionStatus.rejected, note: 'Foto tempat usaha kurang jelas.', decided: d(10, 13, 45)),
    ]);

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

  int count(SubmissionStatus status) {
    final shown = _submissions.where((s) => s.status == status).length;
    switch (status) {
      case SubmissionStatus.pending:
        return shown + otherPending;
      case SubmissionStatus.approved:
        return shown + otherApproved;
      case SubmissionStatus.rejected:
        return shown + otherRejected;
    }
  }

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
      final values = [...base];
      if (metric == TrendMetric.approved) values[6] += _approvedThisSession;
      if (metric == TrendMetric.rejected) values[6] += _rejectedThisSession;
      return values;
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

  void decide(String id, {required bool approve, String? note}) {
    final i = _submissions.indexWhere((s) => s.id == id);
    if (i == -1 || _submissions[i].status != SubmissionStatus.pending) return;

    final s = _submissions[i];
    final trimmed = note?.trim();
    _submissions[i] = s.copyWith(
      status: approve ? SubmissionStatus.approved : SubmissionStatus.rejected,
      note: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      decidedAt: DateTime.now(),
    );
    if (approve) {
      _approvedThisSession++;
    } else {
      _rejectedThisSession++;
    }
    log(approve
        ? 'Lapak ${s.name} disetujui.'
        : 'Pengajuan ${s.name} ditolak.');
    notifyListeners();
  }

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
