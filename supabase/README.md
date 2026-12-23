# Lalang — Panduan Supabase (database & login nyata)

Folder ini berisi seluruh rancangan database Lalang: tabel, keamanan (RLS),
fungsi pencarian terdekat (PostGIS), penyimpanan foto, dan data awal.

## 1. Siapkan proyek Supabase
1. Buka supabase.com → **New project**. Pilih region terdekat (mis. Singapore),
   catat password database.
2. **Authentication → Providers → Email**: untuk masa pengembangan matikan
   **Confirm email** (supaya daftar langsung masuk). Nyalakan lagi sebelum rilis.
   Jika dibiarkan menyala, aplikasi tetap jalan: setelah daftar muncul pesan
   "Cek emailmu" dan pengguna masuk setelah mengonfirmasi.

## 2. Jalankan SQL (urut!)
Buka **SQL Editor → New query**, tempel isi tiap berkas, lalu **Run**, urut:

| Berkas | Isi |
|---|---|
| `migrations/001_ekstensi.sql` | mengaktifkan PostGIS |
| `migrations/002_tabel.sql` | semua tabel |
| `migrations/003_fungsi.sql` | trigger, rating, pencarian terdekat, RPC Mitra & Admin |
| `migrations/004_rls.sql` | hak akses & Row Level Security |
| `migrations/005_storage.sql` | bucket foto (batas 1 MB) |
| `migrations/006_data_awal.sql` | kategori & informasi awal |
| `migrations/007_foto_urutan.sql` | izin mengatur urutan foto lapak (tahap 2) |
| `migrations/008_search_history.sql` | tabel & fungsi riwayat pencarian |
| `migrations/009_search_history_perbaikan.sql` | perbaikan 008: RLS, tanpa duplikat, simpan 20 terbaru (**wajib setelah 008**) |
| `migrations/010_hapus_riwayat_pencarian.sql` | hapus satu kata kunci dari riwayat (tahap 3B) |
| `migrations/011_admin_audit_kategori.sql` | jejak audit admin & pengaman hapus kategori (tahap 4) |

Jika ada yang gagal, hentikan di situ dan kirim pesan galatnya (jangan lanjut ke
berkas berikutnya). Semua berkas dibuat untuk dijalankan sekali; jika perlu
mengulang dari awal, hapus tabelnya dulu.

> Fungsi `admin_delete_user` menghapus dari `auth.users`, jadi harus dibuat oleh
> role `postgres` — yang otomatis terjadi saat dijalankan di SQL Editor.

## 3. Buat akun admin
Admin **tidak bisa** dibuat dari aplikasi (sengaja, demi keamanan).
1. Daftar akun biasa lewat aplikasi (atau **Authentication → Users → Add user**).
2. Buka `admin_buat.sql`, ganti emailnya, jalankan di SQL Editor.
3. Masuk lewat layar Masuk yang sama — akun admin otomatis ke dashboard admin,
   apa pun peran yang dipilih.

## 4. Hubungkan aplikasi
1. Di terminal proyek: `flutter pub get`
2. Salin `env.example.json` menjadi `env.json`, isi:
   - `SUPABASE_URL` → **Project Settings → API** (Project URL)
   - `SUPABASE_ANON_KEY` → kunci **anon** (atau **publishable**) — bukan `service_role`!
   - `DEFAULT_LAT`, `DEFAULT_LON`, `DEFAULT_PLACE` → titik awal peta (bawaan:
     `-2.852855`, `118.803236`, `Tapalang Barat, Mamuju`)
3. Pastikan `env.json` tetap ada di `.gitignore` (sudah).
4. Jalankan:
   - Terminal: `flutter run -d chrome --dart-define-from-file=env.json`
   - Android Studio: *Run → Edit Configurations → Additional run args* →
     `--dart-define-from-file=env.json`
   - VS Code (`.vscode/launch.json`): `"args": ["--dart-define-from-file=env.json"]`

Tanpa `env.json`, aplikasi menampilkan layar "Server belum dikonfigurasi".

## 5. Aturan keamanan yang sudah berlaku di server
- Peran (`customer` / `mitra` / `admin`) dan status akun hanya bisa diubah admin
  lewat fungsi khusus — bukan oleh aplikasi. Pendaftaran hanya bisa memilih
  `customer` atau `mitra`.
- Pelanggan/Mitra tidak bisa membaca data akun orang lain; admin bisa.
- Lapak baru selalu `pending`; hanya admin yang bisa menyetujui/menolak.
- Maksimal 3 lapak per akun, 1 lapak buka bersamaan, 5 foto per lapak.
- Tamu dibatasi radius 1 km **di server**, bukan hanya di aplikasi.
- Ulasan: harus login, akun aktif, lapak sudah disetujui, bukan lapak sendiri,
  satu ulasan per lapak.
- Akun yang dibatasi tidak bisa menulis data baru dan semua lapaknya ditutup.
- Kunci `anon`/`publishable` aman ada di aplikasi (dilindungi RLS). **Jangan
  pernah** memakai `service_role` di aplikasi atau menaruhnya di Git.

## 6. Peta & rute: pilih penyedia sebelum rilis
Server tile publik OpenStreetMap dan server rute demo hanya cocok untuk
pengembangan/pemakaian ringan. Pengaturannya ada di satu tempat
(`lib/core/config/map_config.dart`, diatur lewat `env.json`):
`MAP_TILE_URL`, `MAP_ATTRIBUTION`, `ROUTING_BASE_URL`, `MAP_USER_AGENT`.
Ganti penyedia cukup mengubah nilai-nilai itu. Syarat & batas gratis tiap
penyedia berubah-ubah — baca halaman resmi sebelum memutuskan.

## 7. Menyetujui lapak
Lapak baru selalu berstatus *menunggu verifikasi*. Masuk sebagai admin, buka
**Verifikasi**, lalu setujui atau tolak dengan alasan. Jangan mengubah status
lewat SQL: keputusan itu tidak tercatat di jejak audit.

## 8. Informasi untuk pengguna
Isi menu admin **Informasi** yang diterbitkan tampil di aplikasi sesuai sasaran
(Semua / Pelanggan / Mitra; tamu dianggap pelanggan):

| Jenis | Tampil di |
|---|---|
| Kebijakan | Kebijakan Privasi |
| Bantuan | Pusat Bantuan (judul = pertanyaan, isi = jawaban) |
| Panduan, Artikel, Pengumuman | Panduan |

Begitu ada satu isi terbit untuk Kebijakan, Bantuan, atau Panduan, seluruh teks
bawaan aplikasi untuk jenis itu diganti. Terbitkan setelah isinya lengkap.
Sasaran hanya mengatur tampilan, bukan kerahasiaan: semua isi yang terbit bisa
dibaca siapa pun lewat API.

## 9. Berkas foto di Storage
`admin_delete_user` menghapus data akun, tetapi **belum** menghapus berkas
fotonya di bucket `lapak-photos` dan `news-photos` (folder pertama = id akun).
Jangan menghapus baris `storage.objects` lewat SQL: berkasnya tetap tertinggal.
Hapus lewat **Storage** di Dashboard atau Storage API.

## 10. Status
Tahap 1–4 sudah diuji. Sejak tahap 5A tidak ada lagi data usaha contoh di
aplikasi. Rincian tahap ada di `CLAUDE.md`.
