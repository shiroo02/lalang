import 'dart:math' as math;

/// Jari-jari rata-rata bumi dalam kilometer.
const double earthRadiusKm = 6371.0;

/// Apakah pasangan (lat, lon) berada dalam rentang koordinat yang sah.
bool isValidCoordinate(double lat, double lon) {
  return lat.isFinite &&
      lon.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lon >= -180 &&
      lon <= 180;
}

double _toRadians(double degrees) => degrees * math.pi / 180.0;

/// Menghitung jarak garis lurus (great-circle) antara lokasi pengguna dan
/// lokasi target UMKM memakai rumus Haversine.
///
/// Semua koordinat dalam derajat desimal. Mengembalikan jarak dalam
/// **kilometer**, dibulatkan ke **2 angka desimal** (resolusi ±10 m).
///
/// Melempar [ArgumentError] jika koordinat tidak valid (NaN, lat di luar
/// -90..90, atau lon di luar -180..180).
///
/// ```dart
/// final km = calculateHaversineDistance(-6.8915, 107.6107, -6.8890, 107.6116);
/// // 0.3 → sekitar 300 m
/// ```
double calculateHaversineDistance(
  double userLat,
  double userLon,
  double targetLat,
  double targetLon,
) {
  if (!isValidCoordinate(userLat, userLon)) {
    throw ArgumentError('Koordinat pengguna tidak valid: ($userLat, $userLon)');
  }
  if (!isValidCoordinate(targetLat, targetLon)) {
    throw ArgumentError('Koordinat target tidak valid: ($targetLat, $targetLon)');
  }

  final dLat = _toRadians(targetLat - userLat);
  final dLon = _toRadians(targetLon - userLon);
  final lat1 = _toRadians(userLat);
  final lat2 = _toRadians(targetLat);

  // a = sin²(Δφ/2) + cos φ1 · cos φ2 · sin²(Δλ/2)
  final a = (math.pow(math.sin(dLat / 2), 2) +
          math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2))
      .clamp(0.0, 1.0)
      .toDouble(); // clamp: menjaga dari galat pembulatan floating point

  // c = 2 · atan2(√a, √(1−a))
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

  final distanceKm = earthRadiusKm * c;
  return (distanceKm * 100).round() / 100; // 2 angka desimal
}
