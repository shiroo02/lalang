import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import '../lib/core/utils/routing_service.dart';

void main() {
  const from = LatLng(-2.85, 118.80);
  const to = LatLng(-2.86, 118.81);
  const line = {
    'coordinates': [
      [118.80, -2.85],
      [118.805, -2.855],
      [118.81, -2.86],
    ],
  };

  Future<RouteResult> run(Object body,
      {required bool ors,
      int status = 200,
      void Function(http.Request)? check}) {
    final client = MockClient((req) async {
      check?.call(req);
      return http.Response(jsonEncode(body), status);
    });
    return RoutingService(client: client, openRouteService: ors)
        .route(from, to, TravelMode.walk);
  }

  void expectRoute(RouteResult r) {
    expect(r.isFallback, isFalse);
    expect(r.points, hasLength(3));
    expect(r.points.first, from); // urutan lon,lat dibalik dengan benar
    expect(r.distanceMeters, 1500);
    expect(r.durationSeconds, 1080);
  }

  test('OSRM', () async {
    expectRoute(await run({
      'code': 'Ok',
      'routes': [
        {'geometry': line, 'distance': 1500, 'duration': 1080},
      ],
    }, ors: false, check: (req) {
      expect(req.method, 'GET');
      expect(req.url.path, contains('/routed-foot/route/v1/driving/118.8,'));
    }));
  });

  test('OpenRouteService', () async {
    expectRoute(await run({
      'features': [
        {
          'geometry': line,
          'properties': {
            'summary': {'distance': 1500, 'duration': 1080},
          },
        },
      ],
    }, ors: true, check: (req) {
      expect(req.method, 'POST');
      expect(req.url.path, endsWith('/v2/directions/foot-walking/geojson'));
      expect(req.headers, contains('Authorization'));
      expect((jsonDecode(req.body) as Map)['coordinates'], [
        [118.80, -2.85],
        [118.81, -2.86],
      ]);
    }));
  });

  test('gagal atau tidak ada rute: garis lurus', () async {
    for (final r in [
      await run({'error': 'kuota habis'}, ors: true, status: 403),
      await run({'features': []}, ors: true),
      await run({'code': 'NoRoute', 'routes': []}, ors: false),
    ]) {
      expect(r.isFallback, isTrue);
      expect(r.points, [from, to]);
    }
  });
}
