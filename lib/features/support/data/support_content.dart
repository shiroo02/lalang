import '../../admin/data/admin_models.dart' show InfoItem;

/// Isi panduan, Kebijakan Privasi, dan Pusat Bantuan. Yang utama adalah
/// informasi terbit dari admin; teks di sini hanya cadangan bila server kosong
/// atau gagal dimuat.
///
/// CATATAN: ini DRAF awal. Sesuaikan dengan pengolahan data yang sebenarnya
/// dan periksa kembali (termasuk aspek hukum) sebelum aplikasi dirilis.
class ContentSection {
  const ContentSection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

class FaqItem {
  const FaqItem(this.question, this.answer);

  final String question;
  final String answer;
}

class FaqGroup {
  const FaqGroup(this.title, this.items);

  final String title;
  final List<FaqItem> items;
}

class SupportContent {
  SupportContent._();

  static List<ContentSection> _sections(List<InfoItem> items, String type) => [
        for (final i in items)
          if (i.type == type) ContentSection(i.title, [i.body]),
      ];

  static List<ContentSection> guideFrom(List<InfoItem> items,
      {required bool mitra}) {
    final server = _sections(items, 'Panduan');
    if (server.isNotEmpty) return server;
    return mitra ? mitraGuide : customerGuide;
  }

  static List<ContentSection> privacyFrom(List<InfoItem> items) {
    final server = _sections(items, 'Kebijakan');
    return server.isEmpty ? privacy : server;
  }

  /// Isi entri bawaan "Pusat Bantuan" (`006_data_awal.sql`): hanya mengulang
  /// judul layar, jadi tidak ditampilkan sebagai pertanyaan.
  static const String _defaultHelpBody =
      'Pertanyaan umum dan kontak admin Lalang.';

  static List<FaqGroup> faqFrom(List<InfoItem> items) {
    final server = [
      for (final i in items)
        if (i.type == 'Bantuan' && i.body != _defaultHelpBody)
          FaqItem(i.title, i.body),
    ];
    return server.isEmpty ? faq : [FaqGroup('', server)];
  }

  static const String adminWhatsApp = '6285256963060';
  static const String adminEmail = 'azusasa48@gmail.com';

  static const String privacyUpdated = 'Desember 2026';

  static const List<ContentSection> privacy = [
    ContentSection('Tentang kebijakan ini', [
      'Kebijakan ini menjelaskan data apa yang dikumpulkan Lalang, untuk apa '
          'data itu dipakai, dan pilihan yang kamu miliki. Dengan memakai '
          'Lalang, kamu menyetujui praktik yang dijelaskan di sini.',
    ]),
    ContentSection('Data yang kami kumpulkan', [
      '• Data akun: nama, alamat email, dan kata sandi (disimpan secara aman '
          'oleh penyedia autentikasi). Untuk Mitra, ditambah nomor WhatsApp '
          'aktif.',
      '• Lokasi perangkat: hanya saat kamu memakai Jelajahi, Scan Area, atau '
          'fitur lain yang membutuhkan lokasi.',
      '• Aktivitas di aplikasi: lapak favorit, ulasan yang kamu tulis, dan '
          'riwayat pencarian.',
      '• Data usaha (khusus Mitra): nama usaha, kategori, deskripsi, foto, '
          'jam operasional, dan titik lokasi usaha.',
    ]),
    ContentSection('Bagaimana kami memakai data', [
      '• Menampilkan UMKM dan jasa terdekat dari lokasimu dan menghitung '
          'jaraknya.',
      '• Menyimpan lapak favorit dan menampilkan ulasanmu.',
      '• Mengirim notifikasi, misalnya saat ada lapak baru di sekitarmu.',
      '• Bagi Mitra: menampilkan statistik penayangan, klik rute, dan klik '
          'WhatsApp pada usahanya, serta memverifikasi lapak.',
      '• Memberikan bantuan dan meningkatkan layanan.',
    ]),
    ContentSection('Tentang lokasi', [
      'Lalang meminta izin lokasi hanya untuk menemukan usaha di sekitarmu. '
          'Lokasimu tidak ditampilkan kepada pengguna lain.',
      'Jika kamu menolak izin lokasi, fitur berbasis lokasi tidak bisa dipakai '
          'penuh. Kamu dapat mengubah izin kapan saja lewat pengaturan '
          'perangkat.',
      'Untuk Mitra yang memakai mode keliling, lokasi usaha dibagikan ke peta '
          'pelanggan selama "Bagikan Lokasi Real-time" menyala, dan berhenti '
          'saat dimatikan.',
    ]),
    ContentSection('Mode tamu', [
      'Tanpa akun, kamu tetap bisa menjelajah usaha. Kami tidak menyimpan '
          'favorit atau ulasan atas namamu, dan beberapa fitur dibatasi.',
    ]),
    ContentSection('Berbagi data dengan pihak lain', [
      'Kami tidak menjual data pribadimu.',
      'Data dapat diproses oleh penyedia layanan yang membantu aplikasi '
          'berjalan, seperti penyedia basis data, penyimpanan, dan peta. '
          'Penyedia peta dapat menerima alamat IP perangkatmu saat memuat '
          'tampilan peta.',
      'Ulasan yang kamu tulis dapat dilihat oleh pengguna lain.',
    ]),
    ContentSection('Penyimpanan dan keamanan', [
      'Data disimpan selama akunmu aktif atau selama diperlukan untuk '
          'menjalankan layanan. Kami menerapkan langkah pengamanan yang wajar, '
          'namun tidak ada sistem yang sepenuhnya bebas risiko.',
    ]),
    ContentSection('Hak kamu', [
      'Kamu dapat menghapus akunmu lewat menu Akun > Hapus Akun. '
          'Profil, lapak, foto, favorit, dan ulasanmu ikut terhapus permanen '
          'dan tidak bisa dikembalikan. Laporan yang pernah kamu kirim dan '
          'catatan tindakan admin dapat tetap tersimpan.',
      'Akun yang sedang dibatasi tidak bisa dihapus sendiri. Hubungi admin '
          'lewat Pusat Bantuan.',
      'Untuk meminta akses atau perbaikan data, hubungi kami lewat Pusat '
          'Bantuan.',
    ]),
    ContentSection('Perubahan kebijakan', [
      'Kebijakan ini dapat diperbarui. Perubahan penting akan diinformasikan '
          'melalui aplikasi.',
    ]),
  ];

  static const String termsUpdated = 'Desember 2026';

  static const List<ContentSection> terms = [
    ContentSection('Tentang layanan', [
      'Lalang membantu kamu menemukan toko, UMKM, dan jasa di sekitarmu. '
          'Dengan memakai Lalang, kamu menyetujui ketentuan ini.',
    ]),
    ContentSection('Akun', [
      '• Isi data dengan benar dan jaga kerahasiaan kata sandimu.',
      '• Tanpa akun, kamu tetap bisa menjelajah dengan fitur terbatas.',
      '• Akun yang melanggar ketentuan dapat dibatasi atau dihapus admin.',
    ]),
    ContentSection('Untuk Mitra', [
      '• Satu akun dapat memiliki maksimal 3 lapak, dan hanya satu yang bisa '
          'buka dalam satu waktu.',
      '• Data lapak harus benar dan milikmu sendiri atau dengan izin '
          'pemiliknya.',
      '• Lapak baru ditinjau admin sebelum tampil ke pelanggan.',
    ]),
    ContentSection('Ulasan, kabar, dan foto', [
      'Jangan mengunggah konten yang palsu, menyinggung, melanggar hukum, '
          'atau memuat data pribadi orang lain. Konten yang dilaporkan dapat '
          'disembunyikan admin.',
    ]),
    ContentSection('Transaksi', [
      'Lalang tidak memproses pembayaran atau pengiriman. Harga, kualitas, dan '
          'kesepakatan adalah tanggung jawab pelanggan dan Mitra.',
    ]),
    ContentSection('Batas layanan', [
      'Lokasi, jam buka, jarak, dan rute dapat berbeda dari keadaan di '
          'lapangan. Layanan dapat berubah atau terhenti sementara.',
    ]),
    ContentSection('Perubahan ketentuan', [
      'Ketentuan ini dapat diperbarui. Perubahan penting akan diinformasikan '
          'melalui aplikasi.',
    ]),
  ];

  static const List<FaqGroup> faq = [
    FaqGroup('Umum', [
      FaqItem(
        'Apa itu Lalang?',
        'Lalang membantu kamu menemukan toko, UMKM, dan jasa terdekat di '
            'sekitarmu, sekaligus membantu pelaku usaha lokal lebih mudah '
            'ditemukan.',
      ),
      FaqItem(
        'Apakah Lalang gratis dipakai?',
        'Ya, menjelajah, memindai area, dan menghubungi usaha tidak dipungut '
            'biaya.',
      ),
    ]),
    FaqGroup('Scan & Lokasi', [
      FaqItem(
        'Bagaimana cara kerja Scan Area?',
        'Pilih jenis usaha dan radius, lalu mulai scan. Lalang mencari usaha '
            'yang jaraknya sesuai dari lokasimu dan mengurutkannya dari yang '
            'terdekat.',
      ),
      FaqItem(
        'Kenapa radius scan saya dibatasi?',
        'Tanpa akun, radius scan dibatasi 1 km. Masuk atau daftar untuk '
            'memilih radius 100 m sampai 10 km.',
      ),
      FaqItem(
        'Kenapa hasil scan kosong?',
        'Belum ada usaha terdaftar pada radius dan jenis usaha yang kamu '
            'pilih. Coba perbesar radius (khusus pengguna yang sudah login) '
            'atau pilih jenis usaha lain.',
      ),
      FaqItem(
        'Lokasi saya tidak terdeteksi, bagaimana?',
        'Pastikan GPS menyala dan izin lokasi untuk Lalang diaktifkan di '
            'pengaturan perangkat, lalu coba lagi.',
      ),
    ]),
    FaqGroup('Akun', [
      FaqItem(
        'Apa bedanya memakai akun dan tanpa akun?',
        'Dengan akun, kamu bisa menyimpan lapak favorit, menulis ulasan, dan '
            'memilih radius scan 100 m sampai 10 km. Tanpa akun, fitur-fitur '
            'itu dibatasi.',
      ),
      FaqItem(
        'Bagaimana menyimpan lapak favorit?',
        'Masuk ke akunmu, lalu ketuk ikon hati pada lapak. Daftar favorit '
            'ada di menu Tersimpan.',
      ),
      FaqItem(
        'Bagaimana menulis ulasan?',
        'Buka halaman detail lapak, ketuk "Beri Ulasan", pilih bintang, lalu '
            'ceritakan pengalamanmu. Ulasan hanya bisa ditulis oleh pengguna '
            'yang sudah login.',
      ),
      FaqItem(
        'Saya lupa kata sandi.',
        'Di layar Masuk, ketuk "Lupa kata sandi?" lalu masukkan email '
            'terdaftar untuk menerima tautan atur ulang.',
      ),
    ]),
    FaqGroup('Untuk Mitra', [
      FaqItem(
        'Bagaimana mendaftarkan usaha?',
        'Pilih peran Penyedia UMKM/Jasa saat mendaftar, isi data usaha, lalu '
            'ajukan verifikasi. Lapak tampil ke pelanggan setelah disetujui.',
      ),
      FaqItem(
        'Kenapa hanya satu lapak yang bisa buka?',
        'Agar pelanggan melihat lokasi yang tepat. Membuka satu lapak akan '
            'menutup lapak lain yang sedang buka.',
      ),
      FaqItem(
        'Verifikasi lapak saya ditolak, apa yang harus dilakukan?',
        'Perbarui foto atau data sesuai alasan penolakan yang tertera di '
            'kartu lapak, lalu ajukan verifikasi kembali.',
      ),
      FaqItem(
        'Apa itu mode keliling dan Live GPS?',
        'Untuk usaha yang berpindah-pindah. Lokasimu dibagikan ke peta '
            'pelanggan selama fitur ini menyala dan diperbarui setiap 2-3 '
            'menit.',
      ),
    ]),
  ];

  static const List<ContentSection> customerGuide = [
    ContentSection('Temukan usaha di sekitarmu', [
      'Aktifkan lokasi, lalu lihat Beranda atau buka Jelajahi untuk melihat '
          'toko, UMKM, dan jasa terdekat di peta.',
    ]),
    ContentSection('Pakai Scan Area', [
      'Pilih jenis usaha dan radius, lalu mulai scan. Hasilnya diurutkan dari '
          'yang terdekat. Tanpa akun, radius dibatasi 1 km.',
    ]),
    ContentSection('Hubungi dan kunjungi', [
      'Di halaman detail lapak kamu bisa melihat jam buka, meminta rute, atau '
          'menghubungi pemiliknya lewat WhatsApp.',
    ]),
    ContentSection('Simpan dan beri ulasan', [
      'Dengan akun, kamu bisa menyimpan lapak favorit dan menulis satu ulasan '
          'untuk tiap lapak.',
    ]),
  ];

  static const List<ContentSection> mitraGuide = [
    ContentSection('Daftarkan lapak pertamamu', [
      'Isi nama lapak, kategori, deskripsi, nomor WhatsApp, rentang harga, '
          'jam operasional, titik lokasi di peta, dan foto. Setelah itu ajukan '
          'verifikasi.',
    ]),
    ContentSection('Pakai foto yang meyakinkan', [
      'Gunakan foto yang terang dan jelas: tampak depan usaha, produk, atau '
          'hasil kerjamu. Maksimal 5 foto; tiap foto otomatis dikecilkan di '
          'bawah 1 MB.',
    ]),
    ContentSection('Atur jam buka dengan benar', [
      'Matikan switch pada hari libur dan perbarui jam sebelum hari besar agar '
          'pelanggan tidak datang saat tutup.',
    ]),
    ContentSection('Buka dan tutup lapak', [
      'Hanya satu lapak yang bisa buka dalam satu waktu. Membuka lapak lain '
          'akan menutup lapak yang sedang buka. Lapak harus sudah disetujui '
          'sebelum bisa dibuka.',
    ]),
    ContentSection('Mode keliling dan Live GPS', [
      'Untuk usaha yang berpindah-pindah, nyalakan "Bagikan Lokasi Real-time" '
          'saat kamu berkeliling. Posisimu diperbarui secara berkala selama '
          'layar Live GPS terbuka.',
    ]),
    ContentSection('Proses verifikasi', [
      'Lapak baru ditinjau admin sebelum tampil ke pelanggan. Jika ditolak, '
          'baca alasannya, perbaiki (biasanya foto atau data), lalu ajukan '
          'ulang.',
    ]),
    ContentSection('Membaca statistik', [
      '"Dilihat" adalah berapa kali profil lapakmu dibuka, "Klik rute" saat '
          'pelanggan meminta arah ke lapakmu, dan "Klik WA" saat pelanggan '
          'menghubungimu lewat WhatsApp. Angka ini bukan jumlah transaksi.',
    ]),
    ContentSection('Aturan akun', [
      'Satu akun dapat memiliki maksimal 3 lapak. Pastikan semua informasi '
          'yang kamu tulis benar dan terbaru.',
    ]),
  ];
}
