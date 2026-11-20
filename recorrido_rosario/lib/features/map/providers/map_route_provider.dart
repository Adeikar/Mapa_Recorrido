import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mapRouteProvider = StreamProvider<MapRouteData>((ref) {
  final client = Supabase.instance.client;
  final controller = StreamController<MapRouteData>();
  var refreshInProgress = false;
  var refreshRequested = false;

  Future<void> refreshRoute() async {
    if (refreshInProgress) {
      refreshRequested = true;
      return;
    }

    refreshInProgress = true;
    try {
      final route = await _loadRouteData(client);
      if (!controller.isClosed) controller.add(route);
    } on Object catch (error, stackTrace) {
      if (!controller.isClosed) controller.addError(error, stackTrace);
    } finally {
      refreshInProgress = false;
      if (refreshRequested && !controller.isClosed) {
        refreshRequested = false;
        unawaited(refreshRoute());
      }
    }
  }

  refreshRoute();
  final channel = client
      .channel('public-map-route')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'events',
        callback: (_) => refreshRoute(),
      )
      .subscribe();

  ref.onDispose(() {
    unawaited(client.removeChannel(channel));
    unawaited(controller.close());
  });

  return controller.stream;
});

Future<MapRouteData> _loadRouteData(SupabaseClient client) async {
  final activeEvent = await client
      .from('events')
      .select('id,route_geojson')
      .eq('is_active', true)
      .maybeSingle();

  if (activeEvent == null) return _loadLocalRoute();

  final routeSource = activeEvent['route_geojson'];
  if (routeSource == null) return _loadLocalRoute();

  return parseMapRouteGeoJson(
    routeSource is String ? jsonDecode(routeSource) : routeSource,
  );
}

Future<MapRouteData> _loadLocalRoute() async {
  const assetPath = 'assets/data/geocompleto.geojson';
  final source = await rootBundle.loadString(assetPath);
  return parseMapRouteGeoJson(jsonDecode(source));
}

(int, int) validateMapRouteGeoJson(Object? decoded) {
  if (decoded is! Map<String, dynamic> ||
      decoded['type'] != 'FeatureCollection' ||
      decoded['features'] is! List) {
    throw const FormatException(
      'El archivo debe ser un GeoJSON FeatureCollection.',
    );
  }

  var segmentCount = 0;
  var pointCount = 0;
  for (final feature in decoded['features'] as List) {
    if (feature is! Map<String, dynamic>) {
      throw const FormatException('El GeoJSON contiene una feature inválida.');
    }

    final geometry = feature['geometry'];
    if (geometry == null) continue;
    if (geometry is! Map<String, dynamic>) {
      throw const FormatException(
        'El GeoJSON contiene una geometría inválida.',
      );
    }
    if (geometry['type'] != 'LineString') continue;

    final coordinates = geometry['coordinates'];
    if (coordinates is! List) {
      throw const FormatException('La ruta no tiene coordenadas válidas.');
    }
    if (coordinates.isEmpty) continue;

    for (final coordinate in coordinates) {
      if (coordinate is! List ||
          coordinate.length < 2 ||
          coordinate[0] is! num ||
          coordinate[1] is! num) {
        throw const FormatException(
          'El GeoJSON contiene coordenadas inválidas.',
        );
      }

      final longitude = (coordinate[0] as num).toDouble();
      final latitude = (coordinate[1] as num).toDouble();
      if (longitude < -180 ||
          longitude > 180 ||
          latitude < -90 ||
          latitude > 90) {
        throw const FormatException('Hay coordenadas fuera de rango.');
      }
    }

    if (coordinates.length < 2) continue;
    segmentCount++;
    pointCount += coordinates.length;
  }

  if (segmentCount == 0) {
    throw const FormatException(
      'No se encontró ningún tramo LineString con al menos dos coordenadas.',
    );
  }

  return (segmentCount, pointCount);
}

MapRouteData parseMapRouteGeoJson(dynamic decoded) {
  if (decoded is! Map<String, dynamic> ||
      decoded['type'] != 'FeatureCollection' ||
      decoded['features'] is! List) {
    throw const FormatException('El GeoJSON debe ser un FeatureCollection.');
  }

  final routeSegments = <List<LatLng>>[];
  final landmarks = <RouteLandmark>[];
  final services = <MapServiceLocation>[];

  final features = decoded['features'] as List;
  for (var index = 0; index < features.length; index++) {
    final feature = features[index];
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
        if (coordinates.isEmpty) continue;

        final segment = coordinates
            .map(_latLngFromGeoJsonCoordinate)
            .toList(growable: false);
        if (segment.length >= 2) {
          routeSegments.add(segment);
        }
      case 'Point':
        final coordinate = geometry['coordinates'];
        final properties = feature['properties'];
        final name = properties is Map<String, dynamic>
            ? properties['name']
            : null;
        final point = _latLngFromGeoJsonCoordinate(coordinate);
        final pointName = name is String && name.trim().isNotEmpty
            ? name.trim()
            : 'Punto del recorrido';
        final category = _serviceCategoryFromName(pointName);

        if (category == null) {
          landmarks.add(RouteLandmark(point: point, name: pointName));
        } else {
          services.add(
            MapServiceLocation(
              id: '$index',
              point: point,
              name: pointName,
              category: category,
            ),
          );
        }
    }
  }

  if (routeSegments.isEmpty) {
    throw const FormatException(
      'El GeoJSON no contiene una ruta con al menos dos puntos.',
    );
  }

  return MapRouteData(
    routeSegments: routeSegments,
    landmarks: landmarks,
    services: services,
  );
}

MapServiceCategory? _serviceCategoryFromName(String name) {
  final normalized = name
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');

  if (normalized.contains('polic')) return MapServiceCategory.police;
  if (normalized.contains('bano')) return MapServiceCategory.restroom;
  if (normalized.contains('medic') ||
      normalized.contains('salud') ||
      normalized.contains('hospital')) {
    return MapServiceCategory.medical;
  }
  if (normalized.contains('comid') || normalized.contains('restaur')) {
    return MapServiceCategory.food;
  }
  if (normalized.contains('farmac')) return MapServiceCategory.pharmacy;
  if (normalized.contains('transporte') ||
      normalized.contains('trasporte') ||
      normalized.contains('parada')) {
    return MapServiceCategory.transport;
  }

  return null;
}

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
  const MapRouteData({
    required this.routeSegments,
    required this.landmarks,
    required this.services,
  });

  final List<List<LatLng>> routeSegments;
  final List<RouteLandmark> landmarks;
  final List<MapServiceLocation> services;
}

class RouteLandmark {
  const RouteLandmark({required this.point, required this.name});

  final LatLng point;
  final String name;
}

enum MapServiceCategory { police, restroom, medical, food, pharmacy, transport }

class MapServiceLocation {
  const MapServiceLocation({
    required this.id,
    required this.point,
    required this.name,
    required this.category,
  });

  final String id;
  final LatLng point;
  final String name;
  final MapServiceCategory category;
}
