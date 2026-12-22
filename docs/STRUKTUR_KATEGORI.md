# Struktur Kode Lalang per Kategori

Semua file memakai import relatif dan berada di satu pohon `lib/`, jadi cukup *unzip* tiap kategori ke root proyek Flutter (isi folder akan bergabung). **Kategori 5 (Core/Shared) wajib ada** karena dipakai oleh semua kategori lain.

Pustaka yang dibutuhkan: `google_fonts`, `geolocator` (lihat `pubspec_snippet.yaml`).

## Peta desain → file

### 1. Auth — PDF `Tampilan_Masuk`
| Hal. | Layar | File |
|---|---|---|
| 1 | Pilih Peran | `features/auth/presentation/screens/role_selection_screen.dart` |
| 2 | Masuk | `.../login_screen.dart` |
| 3 | Daftar Akun Baru | `.../register_screen.dart` |
| 4 | Lupa Kata Sandi (sheet) | `.../widgets/forgot_password_sheet.dart` |

### 2. Mitra — PDF `Tampilan_Peran_Pemilik_Lapak`
| Hal. | Layar | File |
|---|---|---|
| 1 | Pendaftaran Mitra | `features/mitra/presentation/screens/mitra_register_screen.dart` |
| 2 | Lapak Saya | `.../mitra_dashboard_screen.dart` |
| 3 | GPS Keliling Aktif | `.../live_gps_screen.dart` |
| 4 | Statistik Performa | `.../statistics_screen.dart` |
| 5 | Profil Akun Mitra | `.../mitra_account_screen.dart` |
| 6 | Konfirmasi Pindah Lapak | `core/widgets/confirm_dialog.dart` (dipanggil dari dashboard) |
| 7–8 | Tambah Detail Lapak | `.../add_lapak_screen.dart` |
| – | Kerangka tab Mitra | `.../mitra_shell.dart` (tab Home = placeholder, tidak ada desain) |

### 3. Pelanggan — PDF `tampilan_Peran_Pelanggan`
| Hal. | Layar | File |
|---|---|---|
| 1 | Jelajahi | `features/customer/presentation/screens/jelajahi_screen.dart` |
| 2, 9 | Scan Area (+ Lokasi Tidak Aktif) | `.../scan_area_screen.dart`, `.../widgets/location_off_view.dart` |
| 3 | Sedang Memindai | `.../scanning_animation_screen.dart`, `.../widgets/radar_view.dart` |
| 4, 8 | Hasil Scan (+ kosong) | `.../scan_results_screen.dart`, `.../widgets/scan_empty_view.dart` |
| 5 | Rute | `.../route_screen.dart` |
| 6 | Atur Lokasi (sheet) | `.../widgets/atur_lokasi_sheet.dart` |
| 7 | Pencarian Aktif | `.../customer_search_screen.dart` |
| 10 | Detail Lapak | `.../detail_lapak_screen.dart` |
| 11, 14 | Tersimpan (+ belum ada favorit) | `.../favorites_screen.dart`, `.../widgets/favorites_empty_view.dart`, `.../widgets/favorite_lapak_card.dart` |
| 12 | Notifikasi | `.../notifications_screen.dart` |
| 13 | Profil Akun | `.../customer_account_screen.dart` |
| 15 | Beri Ulasan (sheet) | `.../widgets/review_sheet.dart` |
| 16–17 | Home | `.../home_customer_screen.dart` |
| – | Kartu UMKM reusable | `.../widgets/umkm_card.dart` |
| – | Kerangka tab Pelanggan | `.../customer_shell.dart` |

### 4. LBS & Backend
Haversine, service Geolocator, filter radius + data dummy berkoordinat, tes, dan panduan setup (`LBS_SETUP.md`).

### 5. Core / Shared
Tema, validator, formatter, widget bersama (tombol, text field, dialog, header, peta placeholder, dst.), `app/app_navigator.dart`, dan `main.dart`.


## Daftar file per kategori

### Kategori 1 — Auth (Pilih Peran, Masuk, Daftar, Lupa Kata Sandi) (6 file)

- `lib/features/auth/models/user_role.dart`
- `lib/features/auth/presentation/screens/login_screen.dart`
- `lib/features/auth/presentation/screens/register_screen.dart`
- `lib/features/auth/presentation/screens/role_selection_screen.dart`
- `lib/features/auth/presentation/widgets/auth_link_row.dart`
- `lib/features/auth/presentation/widgets/forgot_password_sheet.dart`

### Kategori 2 — Mitra / Penyedia UMKM & Jasa (17 file)

- `lib/features/mitra/data/dummy_lapak.dart`
- `lib/features/mitra/models/business_type.dart`
- `lib/features/mitra/models/day_schedule.dart`
- `lib/features/mitra/models/lapak.dart`
- `lib/features/mitra/presentation/screens/add_lapak_screen.dart`
- `lib/features/mitra/presentation/screens/live_gps_screen.dart`
- `lib/features/mitra/presentation/screens/mitra_account_screen.dart`
- `lib/features/mitra/presentation/screens/mitra_dashboard_screen.dart`
- `lib/features/mitra/presentation/screens/mitra_register_screen.dart`
- `lib/features/mitra/presentation/screens/mitra_shell.dart`
- `lib/features/mitra/presentation/screens/statistics_screen.dart`
- `lib/features/mitra/presentation/widgets/bar_chart_card.dart`
- `lib/features/mitra/presentation/widgets/lapak_card.dart`
- `lib/features/mitra/presentation/widgets/mitra_bottom_nav.dart`
- `lib/features/mitra/presentation/widgets/operating_hours_card.dart`
- `lib/features/mitra/presentation/widgets/photo_upload_grid.dart`
- `lib/features/mitra/presentation/widgets/time_select_field.dart`

### Kategori 3 — Pelanggan (31 file)

- `lib/features/customer/data/dummy_umkm.dart`
- `lib/features/customer/data/favorites_store.dart`
- `lib/features/customer/models/app_notification.dart`
- `lib/features/customer/models/business_category.dart`
- `lib/features/customer/models/review.dart`
- `lib/features/customer/models/scan_params.dart`
- `lib/features/customer/models/umkm.dart`
- `lib/features/customer/presentation/screens/customer_account_screen.dart`
- `lib/features/customer/presentation/screens/customer_search_screen.dart`
- `lib/features/customer/presentation/screens/customer_shell.dart`
- `lib/features/customer/presentation/screens/detail_lapak_screen.dart`
- `lib/features/customer/presentation/screens/favorites_screen.dart`
- `lib/features/customer/presentation/screens/home_customer_screen.dart`
- `lib/features/customer/presentation/screens/jelajahi_screen.dart`
- `lib/features/customer/presentation/screens/notifications_screen.dart`
- `lib/features/customer/presentation/screens/route_screen.dart`
- `lib/features/customer/presentation/screens/scan_area_screen.dart`
- `lib/features/customer/presentation/screens/scan_results_screen.dart`
- `lib/features/customer/presentation/screens/scanning_animation_screen.dart`
- `lib/features/customer/presentation/widgets/atur_lokasi_sheet.dart`
- `lib/features/customer/presentation/widgets/category_choice_tile.dart`
- `lib/features/customer/presentation/widgets/favorite_lapak_card.dart`
- `lib/features/customer/presentation/widgets/favorites_empty_view.dart`
- `lib/features/customer/presentation/widgets/location_off_view.dart`
- `lib/features/customer/presentation/widgets/radar_view.dart`
- `lib/features/customer/presentation/widgets/review_sheet.dart`
- `lib/features/customer/presentation/widgets/scan_empty_view.dart`
- `lib/features/customer/presentation/widgets/scan_filter_chips.dart`
- `lib/features/customer/presentation/widgets/scan_map.dart`
- `lib/features/customer/presentation/widgets/umkm_card.dart`
- `lib/features/customer/presentation/widgets/umkm_image.dart`

### Kategori 4 — LBS & Backend (Haversine, Geolocator, Filter radius) (6 file)

- `LBS_SETUP.md`
- `lib/core/lbs/haversine.dart`
- `lib/core/lbs/location_service.dart`
- `lib/features/customer/data/dummy_umkm_locations.dart`
- `lib/features/customer/data/lbs_filter.dart`
- `test/lbs_test.dart`

### Kategori 5 — Core / Shared + Navigasi Aplikasi (20 file)

- `lib/app/app_navigator.dart`
- `lib/core/theme/app_colors.dart`
- `lib/core/theme/app_theme.dart`
- `lib/core/utils/formatters.dart`
- `lib/core/utils/validators.dart`
- `lib/core/widgets/app_back_button.dart`
- `lib/core/widgets/app_bottom_nav.dart`
- `lib/core/widgets/app_dropdown_field.dart`
- `lib/core/widgets/app_switch.dart`
- `lib/core/widgets/app_text_field.dart`
- `lib/core/widgets/confirm_dialog.dart`
- `lib/core/widgets/info_banner.dart`
- `lib/core/widgets/lalang_brand.dart`
- `lib/core/widgets/map_placeholder.dart`
- `lib/core/widgets/primary_button.dart`
- `lib/core/widgets/profile_widgets.dart`
- `lib/core/widgets/screen_header.dart`
- `lib/core/widgets/status_chip.dart`
- `lib/main.dart`
- `pubspec_snippet.yaml`


## Catatan alur (DEMO)
- Pilih Peran → Masuk/Daftar → langsung masuk ke aplikasi sesuai peran lewat `AppNavigator.enterApp` (ditandai `DEMO`). Ganti dengan pemanggilan setelah login/daftar berhasil di backend.
- Mitra: Daftar → Tambah Detail Lapak. Untuk masuk ke aplikasi Mitra, pilih peran Mitra lalu **Masuk**.
- Data favorit awal (4 lapak) di `FavoritesStore` hanya contoh; kosongkan `_ids` untuk melihat layar "Belum ada favorit".
