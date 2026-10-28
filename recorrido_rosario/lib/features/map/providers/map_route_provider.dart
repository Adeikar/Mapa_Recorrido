import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

final mapRouteProvider = FutureProvider<MapRouteData>((ref) async {
  const assetPath = 'assets/data/recorrido.geojson';
  final source = await rootBundle.loadString(assetPath);
  final decoded = jsonDecode(source);

  if (decoded is! Map<String, dynamic> ||
      decoded['type'] != 'FeatureCollection' ||
      decoded['features'] is! List) {
    throw const FormatException('El GeoJSON debe ser un FeatureCollection.');
  }

  final routePoints = <LatLng>[];
  final landmarks = <RouteLandmark>[];

  for (final feature in decoded['features'] as List) {
    if (feature is! Map<String, dynamic>) {
      throw const FormatException('El GeoJSON contiene una feature inválida.');
    }

    final geometry = feature['geometry'];
    if (geometry == null) {
      continue;
    }
    if (geometry is! Map<String, dynamic>) {
      throw const FormatException(
        'El GeoJSON contiene una geometría inválida.',
      );
    }

    switch (geometry['type']) {
      case 'LineString':
        final coordinates = geometry['coordinates'];
        if (coordinates is! List) {
          throw const FormatException('La ruta no tiene coordenadas válidas.');
        }
        for (final coordinate in coordinates) {
          routePoints.add(_latLngFromGeoJsonCoordinate(coordinate));
        }
      case 'Point':
        final coordinate = geometry['coordinates'];
        final properties = feature['properties'];
        final name = properties is Map<String, dynamic>
            ? properties['name']
            : null;
        landmarks.add(
          RouteLandmark(
            point: _latLngFromGeoJsonCoordinate(coordinate),
            name: name is String && name.isNotEmpty
                ? name
                : 'Punto del recorrido',
          ),
        );
    }
  }

  if (routePoints.length < 2) {
    throw const FormatException(
      'El GeoJSON no contiene una ruta con al menos dos puntos.',
    );
  }

  return MapRouteData(routePoints: routePoints, landmarks: landmarks);
});

LatLng _latLngFromGeoJsonCoordinate(dynamic coordinate) {
  if (coordinate is! List ||
      coordinate.length < 2 ||
      coordinate[0] is! num ||
      coordinate[1] is! num) {
    throw const FormatException('El GeoJSON contiene una coordenada inválida.');
  }

  return LatLng(
    (coordinate[1] as num).toDouble(),
    (coordinate[0] as num).toDouble(),
  );
}

class MapRouteData {
  const MapRouteData({required this.routePoints, required this.landmarks});

  final List<LatLng> routePoints;
  final List<RouteLandmark> landmarks;
}

class RouteLandmark {
  const RouteLandmark({required this.point, required this.name});

  final LatLng point;
  final String name;
}
