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
| `migrations/012_hapus_foto_akun.sql` | izin admin menghapus foto akun yang sudah dihapus (tahap 5A) |
| `migrations/013_hapus_akun_sendiri.sql` | RPC `delete_own_account`: pengguna menghapus akunnya sendiri |

Jika ada yang gagal, hentikan di situ dan kirim pesan galatnya (jangan lanjut ke
berkas berikutnya). Semua berkas dibuat untuk dijalankan sekali; jika perlu
mengulang dari awal, hapus tabelnya dulu.

> Fungsi `admin_delete_user` dan `delete_own_account` menghapus dari `auth.users`, jadi harus dibuat oleh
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

## 6. Peta & rute
Semua diatur lewat `env.json`; kode tidak perlu diubah. Kunci yang tidak ditulis
memakai nilai bawaan. Jangan mengisinya dengan teks kosong.

### Gambar peta (tile)
| Penyedia | Pengaturan |
|---|---|
| OpenStreetMap (bawaan) | Tidak perlu apa-apa. Hanya untuk pemakaian kecil: atribusi harus tampil dan `MAP_USER_AGENT` harus sama dengan applicationId. |
| Lain (MapTiler, Stadia, Thunderforest, dll.) | `MAP_TILE_URL` = URL tile 256 px dari penyedia, memuat `{z}/{x}/{y}` dan kuncinya. `MAP_ATTRIBUTION` = teks atribusi yang diminta penyedia. |

Contoh:
```json
"MAP_TILE_URL": "https://contoh-penyedia.com/{z}/{x}/{y}.png?key=KUNCI",
"MAP_ATTRIBUTION": "Nama Penyedia, OpenStreetMap contributors"
```
Di versi web, browser yang menentukan User-Agent, jadi `MAP_USER_AGENT` hanya
berlaku di HP.

### Rute
| Penyedia | Pengaturan |
|---|---|
| OSRM (bawaan) | Tidak perlu apa-apa: memakai server demo FOSSGIS, hanya untuk pemakaian ringan. Server sendiri: `ROUTING_BASE_URL`, dengan jalur `/routed-foot`, `/routed-bike`, `/routed-car`. |
| OpenRouteService | `ROUTING_PROVIDER` = `ors` dan `ROUTING_API_KEY` = kuncimu. |

Memasang OpenRouteService:
1. Daftar di openrouteservice.org, lalu salin kunci API dari dasbor akun.
2. Isi `ROUTING_PROVIDER` dan `ROUTING_API_KEY` di `env.json`.
3. **Hapus `ROUTING_BASE_URL`** bila masih berisi alamat OSRM. Alamat bawaannya
   `https://api.heigit.org/openrouteservice`; alamat lama
   `api.openrouteservice.org` sudah dimatikan sejak 24 November 2026.

Bila rute gagal atau kuota habis, aplikasi menampilkan garis lurus.

> Kunci peta/rute ikut terbawa di aplikasi web dan APK, jadi bisa dilihat orang.
> Simpan di `env.json` atau GitHub Secrets (tidak di Git), pakai kunci khusus
> Lalang dengan kuota gratis, dan batasi domainnya bila penyedia mendukung.

## 7. Web di GitHub Pages
Setiap push ke `main` menjalankan `.github/workflows/web.yml`: analyze, tes,
build, lalu terbit di `https://shiroo02.github.io/lalang/`.
1. Repo → **Settings → Pages → Source: GitHub Actions**.
2. Repo → **Settings → Secrets and variables → Actions → New repository secret**:
   - wajib: `SUPABASE_URL`, `SUPABASE_ANON_KEY` (kunci anon/publishable; build
     berhenti bila yang diisi kunci rahasia)
   - opsional, bila ingin beda dari bawaan: `APP_BASE_URL`, `DEFAULT_LAT`,
     `DEFAULT_LON`, `DEFAULT_PLACE`, `MAP_TILE_URL`, `MAP_ATTRIBUTION`,
     `MAP_USER_AGENT`, `ROUTING_PROVIDER`, `ROUTING_BASE_URL`, `ROUTING_API_KEY`
3. Lakukan push. Push pertama sebelum langkah 1 dan 2 akan gagal; jalankan ulang
   dari tab **Actions**.

Tautan lapak berbentuk `https://shiroo02.github.io/lalang/#/lapak/<id>`. Bila
nama repo atau domain berubah, isi `APP_BASE_URL`.

## 8. Tautan email (reset sandi & konfirmasi)
**Authentication → URL Configuration**:
- **Site URL**: `https://shiroo02.github.io/lalang/`
- **Redirect URLs** (tambahkan semua):
  - `lalang://auth-callback` (aplikasi HP)
  - `https://shiroo02.github.io/lalang/` (web)
  - `http://localhost:*/**` (uji di Chrome)

Tautan yang tidak terdaftar akan dialihkan Supabase ke Site URL. Buka tautan di
perangkat (dan browser) yang sama dengan tempat memintanya.

## 9. Menyetujui lapak
Lapak baru selalu berstatus *menunggu verifikasi*. Masuk sebagai admin, buka
**Verifikasi**, lalu setujui atau tolak dengan alasan. Jangan mengubah status
lewat SQL: keputusan itu tidak tercatat di jejak audit.

## 10. Informasi untuk pengguna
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

## 11. Berkas foto di Storage
Menghapus akun dari dashboard admin ikut menghapus fotonya di `lapak-photos` dan
`news-photos` (butuh migrasi 012). Bila gagal, aplikasi menawarkan coba lagi dan
menampilkan nama folder (id akun) untuk dihapus manual lewat **Storage**.
Akun yang dihapus sebelum tahap 5A, atau langsung dari **Authentication →
Users**, fotonya masih tertinggal dan perlu dihapus manual. Jangan menghapus
baris `storage.objects` lewat SQL: berkasnya tetap tertinggal.

Pengguna yang menghapus akunnya sendiri (menu Akun, butuh migrasi 013) memakai
urutan sebaliknya: foto dulu, baru akun. Bila salah satu gagal, akunnya masih ada
dan bisa dicoba lagi. **Jalankan 013 sebelum aplikasi versi 1.0.2 dipakai**: tanpa
itu fotonya terhapus tetapi akunnya tidak. Akun yang dibatasi ditolak sebelum
ada yang dihapus.

## 12. Status
Tahap 1–4 sudah diuji; tahap 5 menunggu uji. Rincian ada di `CLAUDE.md`.

## 13. Rilis Android
`applicationId` adalah `com.lalang.app` dan tidak bisa diganti lagi setelah
terbit di Play Store.

1. Buat keystore **di luar folder proyek**, sekali saja. `keytool` akan meminta
   kata sandi; buat dan simpan sendiri (jangan dikirim ke siapa pun):
   ```
   keytool -genkeypair -v -keystore C:\Users\NAMA\lalang-upload.jks -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Buat berkas `android/key.properties` (sudah ada di `.gitignore`). Pakai garis
   miring `/` pada jalur; untuk PKCS12 kedua kata sandi sama:
   ```
   storeFile=C:/Users/NAMA/lalang-upload.jks
   storePassword=KATA_SANDIMU
   keyAlias=upload
   keyPassword=KATA_SANDIMU
   ```
3. Bangun: `flutter build appbundle --dart-define-from-file=env.json` (Play
   Store) atau `flutter build apk --dart-define-from-file=env.json` (pasang
   langsung).
4. Cadangkan `.jks` dan kata sandinya di tempat aman. Tanpa keduanya aplikasi
   tidak bisa diperbarui.

Tanpa `key.properties`, versi rilis ditandatangani kunci debug dan ditolak Play
Store.
