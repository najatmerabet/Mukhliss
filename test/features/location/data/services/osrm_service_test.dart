import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:mukhliss/features/location/data/services/osrm_service.dart';

void main() {
  const start = LatLng(35.7595, -5.8128);
  const end = LatLng(35.7680, -5.8050);
  const samplePolyline = 'uggyE~hnb@?JOA';

  group('OSRMRoutingService - Nouvelle URL HeiGIT & Fallback OSRM', () {
    test('utilise la nouvelle URL api.heigit.org/openrouteservice/v2/directions et décode la route', () async {
      Uri? capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        expect(request.method, equals('POST'));
        return http.Response(
          jsonEncode({
            'routes': [
              {
                'geometry': samplePolyline,
                'summary': {'distance': 1673.9, 'duration': 1205.2},
              },
            ],
          }),
          200,
        );
      });

      final service = OSRMRoutingService(httpClient: mockClient);
      final info = await service.getRouteInfo(start, end, TransportMode.walking);

      expect(
        capturedUri.toString(),
        equals(
          'https://api.heigit.org/openrouteservice/v2/directions/foot-hiking/json',
        ),
      );
      expect(info, isNotNull);
      expect(info!['distance'], equals(1673.9));
      expect(info['duration'], equals(1205.2));
      expect((info['polyline'] as List<LatLng>).isNotEmpty, isTrue);
    });

    test('bascule automatiquement sur OSRM si ORS renvoie une erreur (ex: 410/429)', () async {
      final calledUrls = <String>[];
      final mockClient = MockClient((request) async {
        calledUrls.add(request.url.toString());
        if (request.url.host == 'api.heigit.org') {
          return http.Response('Gone or Quota exceeded', 429);
        }
        expect(request.url.host, equals('router.project-osrm.org'));
        return http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'geometry': samplePolyline,
                'distance': 1390.0,
                'duration': 110.0,
              },
            ],
          }),
          200,
        );
      });

      final service = OSRMRoutingService(httpClient: mockClient);
      final info = await service.getRouteInfo(start, end, TransportMode.walking);

      expect(calledUrls.length, equals(2));
      expect(calledUrls.first, contains('api.heigit.org/openrouteservice'));
      expect(calledUrls.last, contains('router.project-osrm.org/route/v1'));
      expect(info, isNotNull);
      expect(info!['distance'], equals(1390.0));
      // Durée ajustée pour la marche (~1390 / 1.39 = 1000s)
      expect(info['duration'], closeTo(1000.0, 0.1));
      expect((info['polyline'] as List<LatLng>).isNotEmpty, isTrue);
    });

    test('retourne null si ORS et OSRM échouent tous les deux', () async {
      final mockClient = MockClient((_) async => http.Response('Error', 500));
      final service = OSRMRoutingService(httpClient: mockClient);

      final info = await service.getRouteInfo(start, end, TransportMode.driving);
      final coords = await service.getRouteCoordinates(
        start,
        end,
        TransportMode.driving,
      );

      expect(info, isNull);
      expect(coords, isEmpty);
    });

    test('rejette des coordonnées invalides (0.0, 0.0) sans appeler le réseau', () async {
      int requestCount = 0;
      final mockClient = MockClient((_) async {
        requestCount++;
        return http.Response('', 200);
      });

      final service = OSRMRoutingService(httpClient: mockClient);
      final info = await service.getRouteInfo(
        start,
        const LatLng(0.0, 0.0),
        TransportMode.walking,
      );

      expect(info, isNull);
      expect(requestCount, equals(0));
    });
  });
}
