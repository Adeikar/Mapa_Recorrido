import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mapRouteProvider = StreamProvider<MapRouteData>((ref) {
  final client = Supabase.instance.client;
  final controller = StreamController<MapRouteData>();

  Future<void> refreshRoute() async {
    try {
      final route = await _loadRouteData(client);
      if (!controller.isClosed) controller.add(route);
    } on Object catch (error, stackTrace) {
      if (!controller.isClosed) controller.addError(error, stackTrace);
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
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'services',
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

  final localRoute = await _loadLocalRoute();
  if (activeEvent == null) return localRoute;

  final routeSource = activeEvent['route_geojson'];
  final route = routeSource == null
      ? localRoute
      : parseMapRouteGeoJson(
          routeSource is String ? jsonDecode(routeSource) : routeSource,
        );
  final serviceRows = await client
      .from('services')
      .select('id,type,name,latitude,longitude')
      .eq('event_id', activeEvent['id'])
      .eq('is_active', true)
      .order('name');

  return MapRouteData(
    routeSegments: route.routeSegments,
    landmarks: route.landmarks,
    services: serviceRows.isEmpty
        ? route.services
        : serviceRows.map(_mapServiceFromRow).toList(growable: false),
  );
}

Future<MapRouteData> _loadLocalRoute() async {
  const assetPath = 'assets/data/geocompleto.geojson';
  final source = await rootBundle.loadString(assetPath);
  return parseMapRouteGeoJson(jsonDecode(source));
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

MapServiceLocation _mapServiceFromRow(Map<String, dynamic> row) {
  final id = row['id'];
  final name = row['name'];
  final type = row['type'];
  final latitude = row['latitude'];
  final longitude = row['longitude'];
  if (id == null ||
      name is! String ||
      type is! String ||
      latitude is! num ||
      longitude is! num) {
    throw const FormatException(
      'La tabla de servicios contiene una ubicación inválida.',
    );
  }

  final category = _serviceCategoryFromType(type);
  if (category == null) {
    throw FormatException('Tipo de servicio no reconocido: $type');
  }

  return MapServiceLocation(
    id: id.toString(),
    point: LatLng(latitude.toDouble(), longitude.toDouble()),
    name: name,
    category: category,
  );
}

MapServiceCategory? _serviceCategoryFromType(String type) {
  final normalized = type
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');

  return switch (normalized) {
    'police' || 'policia' => MapServiceCategory.police,
    'restroom' ||
    'bathroom' ||
    'bano' ||
    'banos' => MapServiceCategory.restroom,
    'medical' ||
    'health' ||
    'medico' ||
    'atencion medica' => MapServiceCategory.medical,
    'food' || 'comida' => MapServiceCategory.food,
    'pharmacy' || 'farmacia' => MapServiceCategory.pharmacy,
    'transport' || 'transporte' => MapServiceCategory.transport,
    _ => null,
  };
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
