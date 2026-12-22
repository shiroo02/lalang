import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/map_config.dart';

/// Moda perjalanan beserta profil rute dan perkiraan kecepatan (cadangan).
enum TravelMode {
  walk('Jalan kaki', Icons.directions_walk, 'routed-foot', 70, 'Rute jalan kaki'),
  bike('Sepeda', Icons.directions_bike, 'routed-bike', 250, 'Rute sepeda'),
  car('Mobil', Icons.directions_car, 'routed-car', 400, 'Rute mobil');

  const TravelMode(
    this.label,
    this.icon,
    this.profile,
    this.fallbackMetersPerMinute,
    this.chip,
  );

  final String label;
  final IconData icon;

  /// Nama instance di routing.openstreetmap.de.
  final String profile;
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

/// Menghitung rute lewat server demo OSRM milik FOSSGIS (data OpenStreetMap).
///
/// CATATAN: server demo hanya untuk pemakaian wajar dan non-komersial
/// (maks. 1 permintaan/detik, tanpa jaminan). Untuk rilis, pakai layanan
/// rute sendiri/berlangganan.
/// Jika gagal (offline, diblokir, tidak ada jalan), hasilnya garis lurus.
class RoutingService {
  const RoutingService();

  static const String _base = MapConfig.routingBaseUrl;

  Future<RouteResult> route(LatLng from, LatLng to, TravelMode mode) async {
    final uri = Uri.parse(
      '$_base/${mode.profile}/route/v1/driving/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        if (json['code'] == 'Ok') {
          final routes = json['routes'] as List<dynamic>;
          if (routes.isNotEmpty) {
            final route = routes.first as Map<String, dynamic>;
            final coords =
                (route['geometry'] as Map<String, dynamic>)['coordinates']
                    as List<dynamic>;
            final points = [
              for (final c in coords)
                LatLng(
                  ((c as List<dynamic>)[1] as num).toDouble(),
                  (c[0] as num).toDouble(),
                ),
            ];
            return RouteResult(
              points: points,
              distanceMeters: (route['distance'] as num).toDouble(),
              durationSeconds: (route['duration'] as num).toDouble(),
            );
          }
        }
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
