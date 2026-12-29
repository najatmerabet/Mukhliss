import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mukhliss/features/location/data/services/external_maps_service.dart';

void main() {
  group('ExternalMapsService - Validation coordonnées', () {
    test('accepte des coordonnées marocaines valides', () {
      expect(ExternalMapsService.hasValidCoordinates(35.7595, -5.8128), isTrue);
      expect(ExternalMapsService.hasValidCoordinates(33.5731, -7.5898), isTrue);
    });

    test('rejette (0,0), NaN et valeurs hors limites', () {
      expect(ExternalMapsService.hasValidCoordinates(0.0, 0.0), isFalse);
      expect(ExternalMapsService.hasValidCoordinates(double.nan, -5.8), isFalse);
      expect(ExternalMapsService.hasValidCoordinates(95.0, -5.8), isFalse);
      expect(ExternalMapsService.hasValidCoordinates(35.0, 185.0), isFalse);
    });
  });

  group('ExternalMapsService - Génération URIs & Lancement', () {
    test('Android utilise Google Maps directions puis fallback geo:', () async {
      final launched = <Uri>[];

      final ok = await ExternalMapsService.openDirections(
        latitude: 35.7595,
        longitude: -5.8128,
        label: 'Magasin Test',
        platform: TargetPlatform.android,
        canLaunchChecker: (_) async => true,
        launcher: (uri) async {
          launched.add(uri);
          return true;
        },
      );

      expect(ok, isTrue);
      expect(launched.length, equals(1));
      expect(launched.first.host, equals('www.google.com'));
      expect(launched.first.path, equals('/maps/dir/'));
      expect(launched.first.queryParameters['destination'], equals('35.7595,-5.8128'));
    });

    test('Android bascule sur geo: si https échoue', () async {
      final launched = <Uri>[];

      final ok = await ExternalMapsService.openDirections(
        latitude: 35.7595,
        longitude: -5.8128,
        label: 'Cafe Atlas',
        platform: TargetPlatform.android,
        canLaunchChecker: (_) async => true,
        launcher: (uri) async {
          launched.add(uri);
          return uri.scheme == 'geo';
        },
      );

      expect(ok, isTrue);
      expect(launched.length, equals(2));
      expect(launched.last.scheme, equals('geo'));
      expect(launched.last.queryParameters['q'], contains('35.7595,-5.8128'));
    });

    test('iOS ouvre comgooglemaps:// si installé sinon Apple Plans', () async {
      final launchedWithGoogle = <Uri>[];
      final okGoogle = await ExternalMapsService.openDirections(
        latitude: 35.7595,
        longitude: -5.8128,
        platform: TargetPlatform.iOS,
        canLaunchChecker: (uri) async => uri.scheme == 'comgooglemaps',
        launcher: (uri) async {
          launchedWithGoogle.add(uri);
          return true;
        },
      );

      expect(okGoogle, isTrue);
      expect(launchedWithGoogle.single.scheme, equals('comgooglemaps'));

      final launchedAppleOnly = <Uri>[];
      final okApple = await ExternalMapsService.openDirections(
        latitude: 35.7595,
        longitude: -5.8128,
        platform: TargetPlatform.iOS,
        canLaunchChecker: (_) async => false,
        launcher: (uri) async {
          launchedAppleOnly.add(uri);
          return uri.host == 'maps.apple.com';
        },
      );

      expect(okApple, isTrue);
      expect(launchedAppleOnly.single.host, equals('maps.apple.com'));
      expect(
        launchedAppleOnly.single.queryParameters['daddr'],
        equals('35.7595,-5.8128'),
      );
    });

    test('retourne false sans lancer si coordonnées invalides', () async {
      int calls = 0;
      final ok = await ExternalMapsService.openDirections(
        latitude: 0.0,
        longitude: 0.0,
        platform: TargetPlatform.android,
        launcher: (_) async {
          calls++;
          return true;
        },
      );

      expect(ok, isFalse);
      expect(calls, equals(0));
    });
  });
}
