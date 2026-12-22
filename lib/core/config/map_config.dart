import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Pengaturan peta & rute di SATU tempat. Ganti penyedia cukup lewat
/// `--dart-define` (atau env.json) tanpa mengubah kode.
///
/// PENTING sebelum rilis: server tile publik OpenStreetMap dan server rute
/// demo hanya untuk pengembangan/pemakaian ringan. Pilih penyedia sendiri
/// (lihat catatan di supabase/README.md).
class MapConfig {
  MapConfig._();

  /// Harus sama dengan applicationId aplikasi (android/app/build.gradle).
  static const String userAgentPackage =
      String.fromEnvironment('MAP_USER_AGENT', defaultValue: 'com.example.prk');

  static const String tileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Teks atribusi yang WAJIB tampil sesuai syarat penyedia tile.
  static const String attributionText = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: 'OpenStreetMap contributors',
  );

  /// Server rute (OSRM). Bentuk URL: {base}/{profil}/route/v1/driving/...
  static const String routingBaseUrl = String.fromEnvironment(
    'ROUTING_BASE_URL',
    defaultValue: 'https://routing.openstreetmap.de',
  );

  static TileLayer tileLayer() => TileLayer(
        urlTemplate: tileUrl,
        userAgentPackageName: userAgentPackage,
      );

  static Widget attribution({
    AttributionAlignment alignment = AttributionAlignment.bottomRight,
  }) =>
      RichAttributionWidget(
        alignment: alignment,
        attributions: [TextSourceAttribution(attributionText)],
      );
}
