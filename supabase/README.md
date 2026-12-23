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
1. Di terminal proyek: `flutter pub add supabase_flutter`
2. Salin `env.example.json` menjadi `env.json`, isi:
   - `SUPABASE_URL` → **Project Settings → API** (Project URL)
   - `SUPABASE_ANON_KEY` → kunci **anon** (atau **publishable**) — bukan `service_role`!
3. Tambahkan `env.json` ke `.gitignore`.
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

## 7. Menyetujui lapak untuk uji coba (sebelum dashboard admin tersambung)
Lapak baru selalu berstatus *menunggu verifikasi*, dan dashboard admin baru
tersambung di tahap 4. Untuk menguji buka/tutup, Live GPS, dan kabar, setujui
lapak lewat SQL Editor:

```sql
-- setujui
update public.lapak
   set status = 'approved', approved_at = now(), decided_at = now()
 where name = 'NAMA LAPAK KAMU';

-- atau tolak (untuk menguji alur "ajukan ulang")
update public.lapak
   set status = 'rejected', decision_note = 'Foto kurang jelas', decided_at = now()
 where name = 'NAMA LAPAK KAMU';
```
Lalu tarik layar Lapak Saya ke bawah untuk menyegarkan.

## 8. Tahap pengerjaan
| Tahap | Isi | Status |
|---|---|---|
| 1 | Database, login/daftar nyata, peran dari server, sesi tersimpan, ubah profil & sandi | **siap diuji** |
| 2 | Mitra: lapak, jam buka, foto (Storage), buka/tutup, Live GPS, kabar, statistik | **siap diuji** |
| 3 | Pelanggan: pencarian terdekat (RPC), favorit, ulasan, laporan, notifikasi | |
| 4 | Admin: verifikasi, moderasi, pengguna, informasi, kategori, grafik & ekspor dari data nyata | |
| 5 | Bersih-bersih: hapus seluruh data contoh dari kode | |

Selama tahap 2–4 belum selesai, layar yang belum tersambung masih memakai data
contoh — akun, peran, dan profil sudah nyata sejak tahap 1.
