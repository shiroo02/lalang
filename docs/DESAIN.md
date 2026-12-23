# Desain "Mood A"

Status: tahap A (layar auth) selesai. Layar pelanggan, mitra, dan admin menyusul di tahap B-D;
tombol dan isian di sana sudah ikut berubah karena komponennya dipakai bersama.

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

## Komponen (`core/widgets/`)

| Komponen | Cara pakai |
|---|---|
| `LalangHero` | Paling atas, di luar `SafeArea` atas. `title` (widget, otomatis putih tebal), `subtitle`, `height` (minimum), `showBack`, `showMap` (peta hias dan chip lokasi). |
| `ElevatedFormCard` | Tepat setelah hero dalam satu `Column`; naik menimpa hero 24 px. |
| `PrimaryButton` | Satu aksi utama per layar. `trailingIcon` tampil dalam lingkaran putih, `isLoading` untuk memuat. |
| `SecondaryButton` | Tombol pil bergaris tepi, pendamping tombol utama. |
| `AppTextField` | Isian dengan label di atas dan `prefixIcon` biru. |
| `AppSheet` | Isi bottom sheet (pegangan, judul, X). Buka dengan `AppSheet.show(context, const SheetKu())`. |
| `LalangBrand` | Logo di kotak putih + nama putih, hanya di atas latar biru. |

Kerangka layar:

```dart
Scaffold(
  backgroundColor: Colors.white,
  body: SafeArea(
    top: false, // hero mengisi area status bar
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

"Daftar" selalu lewat `showRegisterRoleSheet(context)`; dari layar Masuk pakai `replace: true`.
