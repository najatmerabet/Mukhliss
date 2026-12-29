import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Service 100% gratuit (sans clé API ni serveur) pour lancer l'application
/// GPS native du téléphone (Google Maps, Apple Plans, Waze, etc.).
class ExternalMapsService {
  ExternalMapsService._();

  static bool hasValidCoordinates(double latitude, double longitude) {
    if (latitude.isNaN ||
        longitude.isNaN ||
        latitude.isInfinite ||
        longitude.isInfinite) {
      return false;
    }
    if (latitude == 0.0 && longitude == 0.0) {
      return false;
    }
    return latitude >= -90 &&
        latitude <= 90 &&
        longitude >= -180 &&
        longitude <= 180;
  }

  /// Construit la liste ordonnée d'URIs à tenter selon la plateforme.
  static List<Uri> buildCandidateUris({
    required double latitude,
    required double longitude,
    String? label,
    TargetPlatform? platform,
  }) {
    final targetPlatform = platform ?? defaultTargetPlatform;
    final dest = '$latitude,$longitude';
    final googleWebMapsUri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      {'api': '1', 'destination': dest},
    );

    if (kIsWeb) {
      return [googleWebMapsUri];
    }

    if (targetPlatform == TargetPlatform.iOS) {
      final googleIosUri = Uri.parse('comgooglemaps://?daddr=$dest&directionsmode=driving');
      final appleMapsUri = Uri.https(
        'maps.apple.com',
        '/',
        {'daddr': dest},
      );
      return [googleIosUri, appleMapsUri, googleWebMapsUri];
    }

    if (targetPlatform == TargetPlatform.android) {
      final queryLabel = (label != null && label.trim().isNotEmpty)
          ? '$dest(${label.trim()})'
          : dest;
      final geoUri = Uri(
        scheme: 'geo',
        path: '0,0',
        queryParameters: {'q': queryLabel},
      );
      return [googleWebMapsUri, geoUri];
    }

    return [googleWebMapsUri];
  }

  /// Ouvre Google Maps / Apple Plans directement vers la destination donnée.
  static Future<bool> openDirections({
    required double latitude,
    required double longitude,
    String? label,
    TargetPlatform? platform,
    Future<bool> Function(Uri uri)? launcher,
    Future<bool> Function(Uri uri)? canLaunchChecker,
  }) async {
    if (!hasValidCoordinates(latitude, longitude)) {
      return false;
    }

    final targetPlatform = platform ?? defaultTargetPlatform;
    final launchFn = launcher ??
        (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
    final canLaunchFn = canLaunchChecker ?? canLaunchUrl;

    final candidates = buildCandidateUris(
      latitude: latitude,
      longitude: longitude,
      label: label,
      platform: targetPlatform,
    );

    for (final uri in candidates) {
      try {
        // Pour les schémas custom (ex: comgooglemaps:// sur iOS), vérifier d'abord si l'app est installée
        if (uri.scheme != 'https' && uri.scheme != 'http') {
          final canLaunch = await canLaunchFn(uri);
          if (!canLaunch) continue;
        }

        if (await launchFn(uri)) {
          return true;
        }
      } catch (e) {
        debugPrint('[ExternalMapsService] Failed to launch $uri: $e');
      }
    }

    return false;
  }
}
