# Lalang — konteks proyek untuk Claude Code

Aplikasi Flutter "Lalang": pencari UMKM/jasa terdekat (berbasis lokasi). Studi kasus Kecamatan Tapalang Barat.
Backend: Supabase (Auth, Postgres + PostGIS, RLS, Storage). Pengembang: Adit (mahasiswa IT). **Bahasa komunikasi dan teks UI: Indonesia.**

- Paket Dart: `lalang` · applicationId: `com.lalang.app` (Android & iOS)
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
| 4 | Admin: verifikasi, moderasi, pengguna (+hapus akun), informasi, kategori (+ikon), tren, ekspor | selesai, diuji |
| 5A | `info_items` di layar panduan/privasi/bantuan, ikon unggahan di peta, samaran nomor di ekspor, bersih-bersih dummy | kode selesai, belum diuji; hapus foto akun terhapus menunggu pilihan Adit |
| 5B | Penyedia peta/rute produksi, titik pusat wilayah, domain tautan bagikan, SMTP, deep link | belum |

### Rincian 4
- `AdminStore` kini salinan data server (`AdminRepository`); setiap tindakan lewat RPC/tabel lalu semua dimuat ulang. Datanya untuk tes: `test/admin_fixture.dart`.

### Rincian 5A
- Panduan, privasi, dan bantuan dibaca dari `info_items` terbit sesuai peran (`support/data/info_repository.dart`, tamu = pelanggan).
  Per jenis: ada isi server → menggantikan seluruh teks cadangan di `support_content.dart`; kosong/gagal → cadangan.
  Kebijakan → layar privasi, Bantuan → tanya jawab, Panduan + Artikel + Pengumuman → `guide_screen.dart`.
- Penanda peta memakai `iconUrl` kategori, dengan ikon bawaan sebagai cadangan (`CategoryIcon`).
- Teks bebas di ekspor lewat `AdminExportBuilder.maskPhones`; kolom catatan admin baru wajib memakai `NotePrivacyHint`.
- Belum: berkas foto milik akun yang dihapus masih tertinggal di Storage. Jangan menghapus `storage.objects` lewat SQL
  (berkasnya jadi yatim); hapus lewat Storage API.
- Belum: tombol Masuk dengan Google, pencarian alamat di "Atur Lokasi", halaman Ketentuan Layanan, kontak admin asli
  (`SupportContent.adminWhatsApp/adminEmail`).

### Rincian 5B
- Titik pusat (dari Adit): `DEFAULT_LAT=-2.852855`, `DEFAULT_LON=118.803236`, `DEFAULT_PLACE="Tapalang Barat, Mamuju"`. Sudah menjadi nilai bawaan.
- Pilih penyedia peta (tile) dan rute produksi (OSM publik dan OSRM demo tidak untuk produksi).
- Domain asli untuk tautan bagikan (`AppLinks.baseUrl`).
- SMTP sendiri (Resend/Brevo): email bawaan Supabase terbatas.
- Deep link agar tautan reset sandi/konfirmasi email membuka aplikasi di HP (saat ini hanya berfungsi di web).

## Yang perlu dicek / dibersihkan
- Pengaturan Supabase: **Authentication → URL Configuration → Redirect URLs** berisi `http://localhost:*/**` (untuk tes reset sandi di Chrome).
  Untuk pengembangan boleh mematikan "Confirm email".

## Cara bekerja dengan Adit
- Jelaskan singkat dan jelas, bahasa Indonesia. Jangan mengulang file yang tidak berubah.
- Jalankan `flutter analyze`/`flutter test` sebelum menyatakan selesai; laporkan galat apa adanya.
- Perubahan database selalu berupa file SQL baru berurutan di `supabase/migrations/` (jangan mengubah migrasi lama yang sudah dijalankan; buat `0xx_perbaikan_*.sql`).
- Jangan mengerjakan tahap berikutnya sebelum Adit mengonfirmasi tahap sebelumnya lolos uji.
