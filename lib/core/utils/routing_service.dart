import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/map_config.dart';

/// Moda perjalanan beserta profil rute dan perkiraan kecepatan (cadangan).
enum TravelMode {
  walk(
    'Jalan kaki',
    Icons.directions_walk,
    'routed-foot',
    'foot-walking',
    70,
    'Rute jalan kaki',
  ),
  bike(
    'Sepeda',
    Icons.directions_bike,
    'routed-bike',
    'cycling-regular',
    250,
    'Rute sepeda',
  ),
  car(
    'Mobil',
    Icons.directions_car,
    'routed-car',
    'driving-car',
    400,
    'Rute mobil',
  );

  const TravelMode(
    this.label,
    this.icon,
    this.osrmProfile,
    this.orsProfile,
    this.fallbackMetersPerMinute,
    this.chip,
  );

  final String label;
  final IconData icon;

  /// Nama instance di routing.openstreetmap.de.
  final String osrmProfile;

  /// Nama profil di OpenRouteService.
  final String orsProfile;
  final int fallbackMetersPerMinute;
  final String chip;
}

class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    this.isFallback = false,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;

  /// `true` jika rute jalan gagal dimuat dan yang tampil hanya garis lurus.
  final bool isFallback;
}

/// Menghitung rute lewat OSRM atau OpenRouteService (lihat [MapConfig]).
/// Jika gagal (offline, diblokir, kuota habis, tidak ada jalan), hasilnya
/// garis lurus.
class RoutingService {
  /// [client] dan [openRouteService] hanya diisi oleh tes.
  const RoutingService({
    this.client,
    this.openRouteService = MapConfig.useOpenRouteService,
  });

  final http.Client? client;
  final bool openRouteService;

  static const String _base = MapConfig.routingBaseUrl;

  Future<http.Response> _osrm(LatLng from, LatLng to, TravelMode mode) =>
      (client?.get ?? http.get)(
        Uri.parse(
          '$_base/${mode.osrmProfile}/route/v1/driving/'
          '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
          '?overview=full&geometries=geojson',
        ),
      );

  Future<http.Response> _ors(LatLng from, LatLng to, TravelMode mode) =>
      (client?.post ?? http.post)(
        Uri.parse('$_base/v2/directions/${mode.orsProfile}/geojson'),
        headers: const {
          'Authorization': MapConfig.routingApiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'coordinates': [
            [from.longitude, from.latitude],
            [to.longitude, to.latitude],
          ],
        }),
      );

  Future<RouteResult> route(LatLng from, LatLng to, TravelMode mode) async {
    try {
      final res = await (openRouteService ? _ors : _osrm)(
        from,
        to,
        mode,
      ).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        // Bentuk jawaban lain melempar galat dan jatuh ke garis lurus.
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final route =
            (json[openRouteService ? 'features' : 'routes'] as List).first
                as Map<String, dynamic>;
        final summary =
            (openRouteService ? (route['properties'] as Map)['summary'] : route)
                as Map<String, dynamic>;
        final coords = (route['geometry'] as Map)['coordinates'] as List;
        return RouteResult(
          points: [
            for (final c in coords.cast<List<dynamic>>())
              LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
          ],
          distanceMeters: (summary['distance'] as num).toDouble(),
          durationSeconds: (summary['duration'] as num).toDouble(),
        );
      }
    } catch (_) {
      // jatuh ke garis lurus di bawah
    }

    final meters = const Distance().as(LengthUnit.Meter, from, to);
    return RouteResult(
      points: [from, to],
      distanceMeters: meters,
      durationSeconds: meters * 1.4 / mode.fallbackMetersPerMinute * 60,
      isFallback: true,
    );
  }
}
