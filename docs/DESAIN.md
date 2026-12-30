# Desain "Mood A"

Status: tahap A (layar auth), B1, B2, C, dan D selesai. **Semua peran selesai: pelanggan, mitra, dan admin**, termasuk
layar bersama (profil, kata sandi, bantuan, panduan, privasi, ketentuan, detail kabar, pilih titik di peta).

## Warna (`core/theme/app_colors.dart`)

| Token | Nilai | Dipakai untuk |
|---|---|---|
| `primary` | `#0066FF` | aksi utama, ikon isian, awal gradien |
| `primaryDark` | `#0A3ABF` | ujung gelap gradien (hero, tombol utama) |
| `primaryLight` | `#EAF2FF` | latar kartu terpilih, kotak ikon |
| `accentOrange` | `#FF6A00` | pin, aksen kecil |
| `accentOrangeLight` | `#FFB38A` | teks oranye di atas biru |
| `navy` | `#0B1F4B` | judul, teks utama |
| `textSecondary` | `#7A869A` | subteks, petunjuk isian |
| `fieldFill` / `border` | `#F5F7FB` / `#E6EAF2` | isian dan garis tepi |

Font: Inter (dari tema). Radius: kartu dan sheet 28, isian 16, tombol pil.

## Ukuran huruf (`core/theme/app_text.dart`)

| Token | Nilai | Dipakai untuk |
|---|---|---|
| `display` | 28 | sapaan, angka besar |
| `title` | 24 | hero besar, sheet, keadaan kosong |
| `header` | 20 | judul layar di header ringkas |
| `section` | 18 | judul bagian |
| `button` | 16 | tombol utama, nama di kartu |
| `body` | 14 | isi, isian form, tautan |
| `caption` | 12 | keterangan, chip, tab |

Jangan menulis angka `fontSize` langsung atau memakai `FittedBox` pada teks (dijaga `test/text_scale_test.dart`; yang
dikecualikan hanya logo, avatar, dan PDF). Teks panjang turun baris; dua tombol berdampingan memakai `ButtonPair`.
Pembesaran huruf dari pengaturan HP dibatasi 1.15 (`AppText.maxScale`) di `main.dart`: kompromi aksesibilitas agar
tata letak utuh. Tes tata letak tetap memakai 1.5.

Gaya snackbar (navy, melayang) dan bentuk dialog diatur sekali di `core/theme/app_theme.dart`; pemanggil cukup
`SnackBar(content: Text(...))`.

Membagikan tautan selalu lewat `shareLink` (`core/utils/share_link.dart`): lembar bagikan bawaan sistem, tanpa sheet buatan
sendiri. Bila tidak didukung (mis. sebagian browser), tautan disalin dan muncul snackbar.

## Komponen (`core/widgets/`)

| Komponen | Cara pakai |
|---|---|
| `LalangHero` | Paling atas di dalam `HeroBody`. Standarnya ringkas (~100 dp + status bar): tombol kembali, `title`, dan `subtitle` satu baris (maks. ~30 huruf). Isi `height` (tinggi minimum) hanya untuk hero besar: Beranda dan layar masuk. `showMap` (peta hias dan chip lokasi), `leading`/`trailing` (pengganti tombol kembali/logo). |
| `HeroBody` | Pembungkus isi `Scaffold` di layar ber-`LalangHero` yang bisa digulir: `SafeArea` bawah + area status bar ditutup biru saat digulir, agar isi tidak menimpa jam/ikon HP. |
| `HeroChip` | Chip transparan di atas hero, mis. jumlah lapak (`trailing`). |
| `ElevatedFormCard` | Tepat setelah hero dalam satu `Column`; naik menimpa hero 24 px. `padding` 16 bila isinya kartu lagi. |
| `PrimaryButton` | Satu aksi utama per layar. `trailingIcon` tampil dalam lingkaran putih, `isLoading` untuk memuat, `danger` merah untuk keluar/melaporkan/menghapus. |
| `SecondaryButton` | Tombol pil bergaris tepi, pendamping tombol utama. |
| `ButtonPair` | Dua tombol berdampingan; otomatis bertumpuk (tombol utama di atas) bila teksnya tidak muat. |
| `AppTextField` | Isian dengan label di atas dan `prefixIcon` biru. |
| `AppSheet` | Isi bottom sheet (pegangan, judul, X). Buka dengan `AppSheet.show(context, const SheetKu())`. Tanpa `title` hanya pegangan (untuk `EmptyState`). |
| `OptionCard` | Pilihan radio di dalam sheet. |
| `PullRefresh` | Tarik ke bawah untuk memuat ulang: `onRefresh` = fungsi muat yang sudah dipakai layar itu, `child` = isi mulai dari hero (tanpa scroll sendiri), `fill` = keadaan kosong di tengah sisa layar. `loadedAt` = juga memuat ulang diam-diam saat aplikasi dibuka lagi dan data berumur lebih dari 60 detik (Beranda, Home mitra). Tidak untuk layar berisi peta atau formulir. |
| `LoadError` | Baris "gagal memuat" + "Coba lagi" di atas isi lama yang tetap tampil. Bila belum ada isi, pakai `EmptyState` dengan tombol "Coba lagi". |
| `EmptyState` | Keadaan kosong, terkunci, atau lokasi mati: ikon, judul, penjelasan, `actions`. |
| `showConfirmDialog` | Dialog konfirmasi; `danger: true` untuk tindakan yang merugikan. |
| `InfoBanner` | Kotak info biru, `title` opsional. |
| `InitialsAvatar`, `ProfileSummary`, `MenuListCard` | Avatar inisial, ringkasan akun, dan daftar menu layar Akun (`MenuItemData.subtitle` opsional). |
| `LalangBrand` | Logo di kotak putih + nama putih, hanya di atas latar biru. |
| `CircleIconButton` | Tombol ikon bulat di atas hero, foto, atau peta. `CircleIconButton.back(context)` untuk kembali; `flat: true` di latar putih. |
| `AppBottomNav` | Navigasi bawah, tab aktif berupa pil biru. |

Khusus pelanggan (`features/customer/presentation/widgets/`):

| Komponen | Cara pakai |
|---|---|
| `MapSheetView` | Peta + panel putih yang bisa ditarik. `sheetFraction` = tinggi awal (Jelajahi 28%, Hasil Scan 35%, Rute 56%). `focusKey` = pin terpilih: panel naik ke 46% dan `MapSheetView.showPin` menggeser peta agar pin tidak tertutup. Isi `UmkmMap.bottomInset` dengan `MapSheetView.overlap` agar atribusi peta tidak tertutup. |
| `UmkmCard.row` / `.vertical` / `.highlighted` / `.saved` | Kartu usaha; `highlighted` punya tombol detail dan rute, `saved` tombol hati dan rute. |
| `OpenStatusChip` | Chip "Buka"/"Tutup". |
| `SearchPill` | Kolom cari palsu yang membuka halaman pencarian. |

Khusus mitra (`features/mitra/presentation/widgets/`):

| Komponen | Cara pakai |
|---|---|
| `SectionCard` | Kartu satu bagian di bawah `ElevatedFormCard`: `title`, `subtitle`, lalu `action` (tautan) atau `trailing`. |
| `LinkText` | Tautan biru tebal, mis. "Ganti lapak ›". |
| `ChoicePill` | Pil pilihan tunggal (periode, filter, lapak). |
| `StatTiles` | Tiga kotak angka: dilihat, klik rute, klik WA. |
| `BottomActionBar` | Tombol aksi form yang menempel di bawah; hilang saat keyboard terbuka. |
| `showLapakPicker` | Sheet memilih lapak. |
| `NoLapakCard` | Isi saat belum ada lapak: memuat, gagal, atau kosong. |
| `ReviewTile`, `RatingStars`, `NewsRows` | Ulasan, bintang, dan daftar kabar ringkas. |
| `PhotoUploadGrid` | Unggah foto lapak dan kabar; foto pertama bertanda "Sampul". |

Khusus admin (`features/admin/presentation/widgets/admin_widgets.dart`); `SectionCard`, `ChoicePill`, dan
`LocationPreviewMap` (tanpa `onTap` = hanya lihat) dipakai ulang dari mitra:

| Komponen | Cara pakai |
|---|---|
| `AdminPage` | Kerangka semua layar admin: hero, `card` yang menimpa hero, lalu `children`. Garis memuat, pesan gagal, dan tombol muat ulang sudah termasuk. `pullRefresh: true` hanya untuk layar daftar. `showBack: true` untuk halaman detail. |
| `SegmentTabs` | Tab atau pilihan tunggal dalam satu pil, mis. "Menunggu (3)"; turun baris bila tidak muat. |
| `AdminListCard` + `AdminTitleRow` + `AdminCardFooter` | Baris daftar yang membuka halaman detail. |
| `ToneChip`, `AdminTone` | Chip status berwarna; `ToneChip.submission(status)` untuk pengajuan. |
| `AdminInfoBox`, `AdminQuoteBox`, `AdminNote` | Kotak info berwarna, kotak abu-abu, dan teks keterangan. |
| `NotePrivacyHint` | Wajib di bawah setiap kolom catatan admin. |
| `confirmDeleteRow` | Hapus informasi/kategori: konfirmasi, lalu snackbar "Urungkan". |

Kerangka layar:

```dart
Scaffold(
  backgroundColor: Colors.white,
  body: HeroBody(
    child: SingleChildScrollView(
      child: Column(children: [
        const LalangHero(showBack: true, title: Text('Judul'), subtitle: 'Subjudul'),
        ElevatedFormCard(child: isi),
      ]),
    ),
  ),
)
```

Peta hias (`LalangHero(showMap: true)`) bergerak terus; matikan dengan `animate: false`. Di tes, nyalakan
`disableAnimations` (contoh: `test/auth_flow_test.dart`) agar `pumpAndSettle` bisa selesai.

Bagian yang naik menimpa hero harus satu `Column` dengan heronya; sebagai anak `ListView` tepi atasnya tidak bisa
diketuk. Tes layar pelanggan dan mitra memakai server tiruan di `test/customer_fixture.dart`; layar baru cukup
ditambahkan ke daftar di `test/customer_layout_test.dart`, `test/customer_account_layout_test.dart`,
`test/mitra_layout_test.dart`, atau `test/admin_screens_test.dart` (data admin: `test/admin_fixture.dart`).

"Daftar" selalu lewat `showRegisterRoleSheet(context)`; dari layar Masuk pakai `replace: true`.
