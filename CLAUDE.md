# Lalang — konteks proyek untuk Claude Code

Aplikasi Flutter "Lalang": pencari UMKM/jasa terdekat (berbasis lokasi). Studi kasus Kecamatan Tapalang Barat.
Backend: Supabase (Auth, Postgres + PostGIS, RLS, Storage). Pengembang: Adit (mahasiswa IT). **Bahasa komunikasi dan teks UI: Indonesia.**

- Paket Dart: `lalang` · applicationId: `com.example.prk`
- Dijalankan di Chrome (emulator Android: DNS peta rusak):
  `flutter run -d chrome --dart-define-from-file=env.json`
- Cek setelah mengubah kode: `flutter analyze` dan `flutter test`. Jalankan sendiri dan perbaiki galatnya.

## Tiga peran
- **customer** (pelanggan; mode tamu dibatasi radius 1 km, login maks 10 km, dibatasi di server)
- **mitra** (pemilik lapak: maks 3 lapak/akun, hanya 1 buka sekaligus, lapak baru `pending`)
- **admin** (hanya admin yang menyetujui/menolak lapak)

## Aturan keamanan (jangan dilanggar)
1. Di aplikasi hanya boleh kunci `anon`/publishable. **Jangan pernah memakai atau menaruh `service_role`** di aplikasi, Git, atau perintah.
2. `env.json` harus ada di `.gitignore`. Contoh isi: `env.example.json`.
3. Peran dan status akun datang dari server (`profiles.role`), tidak dari input pengguna atau kode aplikasi.
   Peran tak dikenal tidak pernah menjadi admin. Admin selalu ke dashboard admin; customer/mitra yang salah peran ditolak lalu sign-out.
4. Akun admin tidak bisa dibuat dari aplikasi, hanya lewat `supabase/admin_buat.sql`.
5. Ekspor admin tidak boleh memuat nomor WhatsApp, alamat lengkap, atau kata sandi.
6. Hapus akun lewat Supabase **Authentication → Users** (atau RPC `admin_delete_user`), jangan lewat tabel `profiles` (membuat akun yatim).

## Struktur kode (`lib/`)
- `core/config` (`app_config`, `map_config`, `app_defaults`), `core/backend` (`backend`, `auth_service`, `storage_urls`),
  `core/session` (`session_store`, `profile_store`), `core/utils`, `core/widgets`, `core/theme`
- `app/` (`app_gate`, `app_navigator`), `main.dart`
- `features/auth`, `features/account`, `features/customer`, `features/mitra`, `features/news`, `features/admin`, `features/support`
- Pola: `data/*_repository.dart` (akses Supabase) + `*_store.dart` (state) + `*_mapper.dart` (baris DB → model) + `presentation/`.
- Konfigurasi lewat `--dart-define`: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `MAP_USER_AGENT`, `MAP_TILE_URL`, `MAP_ATTRIBUTION`,
  `ROUTING_BASE_URL`, `DEFAULT_LAT`, `DEFAULT_LON`, `DEFAULT_PLACE`.
- Dart tidak punya `double.fromEnvironment`: koordinat dibaca lewat `String.fromEnvironment` + `double.tryParse` (bukan const).

## Database (`supabase/`)
Skrip dijalankan **manual berurutan** di SQL Editor Supabase (Claude Code hanya menulis filenya):
`001_ekstensi` · `002_tabel` · `003_fungsi` · `004_rls` · `005_storage` · `006_data_awal` · `007_foto_urutan` · `008_search_history` · `009_search_history_perbaikan` · `010_hapus_riwayat_pencarian` · `011_admin_audit_kategori`.
Detail dan panduan setup: `supabase/README.md`. Semua tabel ber-RLS; hak akses minimal (revoke-all lalu grant seperlunya).
Fungsi penting: `nearby_lapak` (PostGIS `ST_DWithin`), `set_lapak_open`, `update_live_location`, `resubmit_lapak`, `track_lapak_event`,
`admin_decide_lapak`, `admin_resolve_report`, `admin_set_restricted`, `admin_delete_user`, `admin_dashboard`, `admin_trend`, `admin_log_export`, `record_search`, `get_search_history`.
Aturan bisnis: rating = rata-rata + skor Bayesian (5 ulasan semu) di view `lapak_ratings` (ulasan `hidden` dikecualikan);
statistik harian memakai hari WITA (Asia/Makassar); foto maks 5 per lapak, dikompres < ~950 KB (batas bucket 1 MB).

## Tahap pengerjaan
Tujuan: **ganti SEMUA data/kode dummy dengan data Supabase asli.**

| Tahap | Isi | Status |
|---|---|---|
| 1 | Login, daftar, peran, profil, ubah sandi, lupa sandi | selesai, diuji |
| 1+ | Layar atur ulang sandi dari tautan email (`reset_password_screen.dart`) | kode dikirim, belum diuji |
| 2 | Mitra: lapak, foto, jam, status buka, GPS langsung, statistik, buat kabar | selesai, diuji (uji "kabar" no. 5 belum) |
| 3A | Pelanggan: Beranda, Jelajahi, Scan Area, kategori, pencarian, Tersimpan, Detail Lapak, rute, statistik | selesai, diuji Adit (kekurangan diperbaiki bersama kalau ditemukan) |
| 3B | Pelanggan: ulasan, laporan, notifikasi, kabar lapak, bisukan kabar, riwayat pencarian dari server | selesai, diuji |
| 4 | Admin: verifikasi, moderasi, pengguna (+hapus akun), informasi, kategori (+ikon), tren, ekspor | kode selesai, belum diuji Adit (jalankan migrasi 011 dulu) |
| 5 | Bersih-bersih dummy, penyedia peta/rute produksi, domain tautan bagikan, SMTP | belum |

### Rincian 3B
- `ReviewsStore` (ulasan) masih di memori → pindah ke tabel `reviews` (unik per `lapak_id`+`user_id`); rating dan jumlah ulasan dari view `lapak_ratings`.
- "Laporkan" (`report_sheet.dart`) masih memanggil `AdminStore.submitReport` → tulis ke tabel `reports` (`reporter_id`, alasan, catatan; unik per pelapor+target).
- Notifikasi pelanggan dari tabel `notifications` (jenis hanya `news`); bisukan kabar lewat `news_mutes`.
- Kabar lapak untuk pelanggan: `lapak_news` + `news_photos` (sisi mitra sudah selesai).
- "Ulasan Lapak"/"Ulasan terbaru" di sisi mitra dari server.
- Riwayat pencarian: sambungkan `customer_search_screen.dart` ke `record_search` / `get_search_history` (saat ini disimpan lokal).

### Rincian 4
- `AdminStore` kini salinan data server (`AdminRepository`); setiap tindakan lewat RPC/tabel lalu semua dimuat ulang. Datanya untuk tes: `test/admin_fixture.dart`.
- Belum ada: layar pelanggan/mitra yang membaca `info_items` (panduan, privasi, dan bantuan masih dari `support_content.dart`);
  penanda peta memakai ikon kategori bawaan, bukan ikon unggahan; berkas foto milik akun yang dihapus tertinggal di Storage.

### Rincian 5
- Titik pusat Tapalang Barat untuk `DEFAULT_LAT/LON/PLACE`: **tanyakan koordinatnya ke Adit, jangan menebak.**
- Pilih penyedia peta (tile) dan rute produksi (OSM publik dan OSRM demo tidak untuk produksi).
- Domain asli untuk tautan bagikan (`AppLinks.baseUrl`).
- SMTP sendiri (Resend/Brevo): email bawaan Supabase terbatas.
- Deep link agar tautan reset sandi/konfirmasi email membuka aplikasi di HP (saat ini hanya berfungsi di web).

## Yang perlu dicek / dibersihkan
- File dummy lama harus **sudah terhapus**; kalau masih ada, hapus: `lib/features/customer/data/dummy_umkm.dart`, `dummy_umkm_locations.dart`,
  `lbs_filter.dart`, `lbs_search_service.dart`, `test/lbs_test.dart`, `test/lbs_search_service_test.dart`.
- `test/widget_test.dart` bawaan Flutter mungkin masih merujuk `MyApp`; ganti/hapus (kelas aplikasi bernama `LalangApp`).
- Pengaturan Supabase: **Authentication → URL Configuration → Redirect URLs** berisi `http://localhost:*/**` (untuk tes reset sandi di Chrome).
  Untuk pengembangan boleh mematikan "Confirm email".

## Cara bekerja dengan Adit
- Jelaskan singkat dan jelas, bahasa Indonesia. Jangan mengulang file yang tidak berubah.
- Jalankan `flutter analyze`/`flutter test` sebelum menyatakan selesai; laporkan galat apa adanya.
- Perubahan database selalu berupa file SQL baru berurutan di `supabase/migrations/` (jangan mengubah migrasi lama yang sudah dijalankan; buat `0xx_perbaikan_*.sql`).
- Jangan mengerjakan tahap berikutnya sebelum Adit mengonfirmasi tahap sebelumnya lolos uji.
