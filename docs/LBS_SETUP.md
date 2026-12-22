# Setup & integrasi LBS (Lalang)

## 1. Dependency
```
flutter pub add geolocator
```

## 2. Izin platform

**Android** — `android/app/src/main/AndroidManifest.xml` (di dalam `<manifest>`, di atas `<application>`):
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

**iOS** — `ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Lalang memakai lokasimu untuk menemukan UMKM dan jasa terdekat.</string>
```

## 3. Hubungkan ke `scan_area_screen.dart`

Tambahkan di `_ScanAreaScreenState` (ganti isi `_activateGps` yang lama):

```dart
import '../../../../core/lbs/location_service.dart';

final _locationService = const LocationService();
UserLocation? _userLocation;

Future<void> _activateGps() async {
  final result = await _locationService.getCurrentLocation();
  if (!mounted) return;

  switch (result) {
    case LocationSuccess(:final location):
      setState(() {
        _userLocation = location;
        _locationActive = true;
      });
    case LocationError(:final failure, :final message):
      if (failure == LocationFailure.serviceDisabled) {
        await _locationService.openLocationSettings();
      } else if (failure == LocationFailure.permissionDeniedForever) {
        await _locationService.openAppSettings();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
```

Panggil juga `_activateGps()` di `initState` agar lokasi diambil saat layar dibuka
(set `_locationActive = false` dulu sampai berhasil).

## 4. Pakai filter radius (nilai Slider dalam meter)

```dart
final nearby = LbsFilter.filterByRadiusMeters(
  umkmList: DummyUmkmLocations.all,          // nanti: data dari Supabase
  userLat: _userLocation!.latitude,
  userLon: _userLocation!.longitude,
  radiusMeters: _radius.round(),              // nilai Slider 100–4000
  categoryIds: _selected,                     // Set<String> kategori terpilih
);
// nearby sudah urut dari terdekat; tiap item punya distanceKm / distanceMeters
```

## 5. Saat pindah ke Supabase
- Tabel UMKM: kolom `latitude` & `longitude` bertipe `double precision`.
- Untuk data besar, saring dulu di server (bounding box atau PostGIS `ST_DWithin`
  lewat RPC), lalu hitung jarak tampilan di klien dengan `calculateHaversineDistance`.

## 6. Tes
```
flutter test test/lbs_test.dart
```
