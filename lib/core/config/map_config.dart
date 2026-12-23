import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Pengaturan peta & rute di SATU tempat. Ganti penyedia cukup lewat
/// `--dart-define` (atau env.json) tanpa mengubah kode.
///
/// PENTING: server tile publik OpenStreetMap dan server OSRM demo hanya untuk
/// pemakaian ringan. Cara memasang penyedia lain: supabase/README.md bagian 6.
class MapConfig {
  MapConfig._();

  /// Harus sama dengan applicationId aplikasi (android/app/build.gradle.kts).
  static const String userAgentPackage =
      String.fromEnvironment('MAP_USER_AGENT', defaultValue: 'com.lalang.app');

  static const String tileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );

  /// Teks atribusi yang WAJIB tampil sesuai syarat penyedia tile.
  static const String attributionText = String.fromEnvironment(
    'MAP_ATTRIBUTION',
    defaultValue: 'OpenStreetMap contributors',
  );

  /// Penyedia rute: `osrm` (bawaan) atau `ors` (OpenRouteService).
  static const bool useOpenRouteService =
      String.fromEnvironment('ROUTING_PROVIDER') == 'ors';

  /// OSRM: {base}/{profil}/route/v1/driving/...
  /// OpenRouteService: {base}/v2/directions/{profil}/geojson
  static const String routingBaseUrl = String.fromEnvironment(
    'ROUTING_BASE_URL',
    defaultValue: useOpenRouteService
        ? 'https://api.heigit.org/openrouteservice'
        : 'https://routing.openstreetmap.de',
  );

  /// Kunci OpenRouteService. Di versi web kunci ini bisa dilihat siapa pun
  /// lewat browser, jadi pakai kunci khusus dengan kuota gratis saja.
  static const String routingApiKey =
      String.fromEnvironment('ROUTING_API_KEY');

  static TileLayer tileLayer() => TileLayer(
        urlTemplate: tileUrl,
        userAgentPackageName: userAgentPackage,
      );

  static Widget attribution({
    AttributionAlignment alignment = AttributionAlignment.bottomRight,
  }) =>
      RichAttributionWidget(
        alignment: alignment,
        // Tampil terbuka sebentar, lalu tetap bisa dibuka lewat tombolnya.
        popupInitialDisplayDuration: const Duration(seconds: 5),
        attributions: [
          TextSourceAttribution(attributionText),
          if (useOpenRouteService)
            const TextSourceAttribution('openrouteservice.org by HeiGIT'),
        ],
      );
}
