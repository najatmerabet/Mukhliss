import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

enum TransportMode { driving, walking, cycling }

class OSRMRoutingService {
  /// Nouvelle URL officielle HeiGIT OpenRouteService (api.openrouteservice.org a été arrêtée le 24/11/2026)
  static const String _baseUrl =
      'https://api.heigit.org/openrouteservice/v2/directions';
  static const String _osrmFallbackBaseUrl =
      'https://router.project-osrm.org/route/v1';
  static const String _apiKey =
      'eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6IjFhM2EwYmZjNTJlMjI1MmU0ZTU0OWViNzJhNjY0OWU2MGVlMTI1YjE4YzEzMWJjOTZlOTgwM2I2IiwiaCI6Im11cm11cjY0In0=';

  final http.Client _httpClient;

  OSRMRoutingService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  String _getModeString(TransportMode mode) {
    switch (mode) {
      case TransportMode.driving:
        return 'driving-car';
      case TransportMode.walking:
        return 'foot-hiking';
      case TransportMode.cycling:
        return 'cycling-regular';
    }
  }

  String _getOsrmProfile(TransportMode mode) {
    switch (mode) {
      case TransportMode.driving:
        return 'driving';
      case TransportMode.walking:
        return 'foot';
      case TransportMode.cycling:
        return 'bicycle';
    }
  }

  bool _areCoordinatesValid(LatLng start, LatLng end) {
    final coords = [start.latitude, start.longitude, end.latitude, end.longitude];
    if (coords.any((v) => v.isNaN || v.isInfinite)) return false;
    if (start.latitude == 0.0 && start.longitude == 0.0) return false;
    if (end.latitude == 0.0 && end.longitude == 0.0) return false;
    return true;
  }

  /// Obtient les coordonnées d'un itinéraire entre deux points.
  Future<List<LatLng>> getRouteCoordinates(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    final info = await getRouteInfo(start, end, mode);
    return (info?['polyline'] as List<LatLng>?) ?? [];
  }

  /// Obtient les détails complets d'un itinéraire (distance, durée, polyline).
  /// Utilise HeiGIT OpenRouteService en priorité, puis bascule sur OSRM en secours.
  Future<Map<String, dynamic>?> getRouteInfo(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    if (!_areCoordinatesValid(start, end)) {
      debugPrint('[Routing] Invalid coordinates: start=$start, end=$end');
      return null;
    }

    final orsRoute = await _fetchOpenRouteServiceInfo(start, end, mode);
    if (orsRoute != null) {
      return orsRoute;
    }

    debugPrint('[Routing] ORS failed, trying OSRM fallback...');
    return await _fetchOsrmFallbackInfo(start, end, mode);
  }

  Future<Map<String, dynamic>?> _fetchOpenRouteServiceInfo(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    try {
      final response = await _makeOpenRouteRequest(start, end, mode);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routes = data['routes'] as List?;
        if (routes == null || routes.isEmpty) return null;

        final route = routes[0];
        final geometry = route['geometry'] as String?;
        if (geometry == null || geometry.isEmpty) return null;

        final points = _decodePolyline(geometry);
        if (points.isEmpty) return null;

        return {
          'distance': (route['summary']?['distance'] as num?)?.toDouble() ?? 0.0,
          'duration': (route['summary']?['duration'] as num?)?.toDouble() ?? 0.0,
          'polyline': points,
        };
      } else {
        debugPrint('[ORS] Error ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[ORS] Error in getRouteInfo: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchOsrmFallbackInfo(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    try {
      final profile = _getOsrmProfile(mode);
      final coords =
          '${start.longitude},${start.latitude};${end.longitude},${end.latitude}';
      final url =
          '$_osrmFallbackBaseUrl/$profile/$coords?overview=full&geometries=polyline';

      final response = await _httpClient
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] != 'Ok') return null;

        final routes = data['routes'] as List?;
        if (routes == null || routes.isEmpty) return null;

        final route = routes[0];
        final geometry = route['geometry'] as String?;
        if (geometry == null || geometry.isEmpty) return null;

        final points = _decodePolyline(geometry);
        if (points.isEmpty) return null;

        final distance = (route['distance'] as num?)?.toDouble() ?? 0.0;
        double duration = (route['duration'] as num?)?.toDouble() ?? 0.0;

        // Le serveur public OSRM estime parfois une durée voiture pour tous les profils :
        // ajuster la durée de secours selon une vitesse réaliste à pied / à vélo.
        if (mode == TransportMode.walking && distance > 0) {
          duration = distance / 1.39; // ~5 km/h
        } else if (mode == TransportMode.cycling && distance > 0) {
          duration = distance / 4.17; // ~15 km/h
        }

        return {
          'distance': distance,
          'duration': duration,
          'polyline': points,
        };
      } else {
        debugPrint('[OSRM Fallback] Error ${response.statusCode}: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('[OSRM Fallback] Error: $e');
      return null;
    }
  }

  Future<http.Response> _makeOpenRouteRequest(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    final modeStr = _getModeString(mode);

    debugPrint('[ORS] Making request for mode: $modeStr');
    debugPrint('[ORS] From: ${start.latitude},${start.longitude}');
    debugPrint('[ORS] To: ${end.latitude},${end.longitude}');
    final url = '$_baseUrl/$modeStr/json';
    final response = await _httpClient
        .post(
          Uri.parse(url),
          headers: {
            'Authorization': _apiKey,
            'Content-Type': 'application/json; charset=utf-8',
            'Accept': 'application/json, application/geo+json',
          },
          body: json.encode({
            'coordinates': [
              [start.longitude, start.latitude],
              [end.longitude, end.latitude],
            ],
            'instructions': false,
            'geometry': true,
          }),
        )
        .timeout(const Duration(seconds: 15));

    debugPrint('[ORS] Response status: ${response.statusCode}');
    return response;
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }

  Future<List<LatLng>> getRouteSteps(
    LatLng start,
    LatLng end,
    TransportMode mode,
  ) async {
    return getRouteCoordinates(start, end, mode);
  }

  /// Formate la distance en texte lisible
  String formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)} km';
    }
  }

  /// Formate la durée en texte lisible
  String formatDuration(double durationInSeconds) {
    if (durationInSeconds < 60) {
      return '${durationInSeconds.toStringAsFixed(0)} sec';
    } else if (durationInSeconds < 3600) {
      final minutes = (durationInSeconds / 60).toStringAsFixed(0);
      return '$minutes min';
    } else {
      final hours = (durationInSeconds / 3600).floor();
      final minutes = ((durationInSeconds % 3600) / 60).toStringAsFixed(0);
      return '${hours}h ${minutes}min';
    }
  }
}
