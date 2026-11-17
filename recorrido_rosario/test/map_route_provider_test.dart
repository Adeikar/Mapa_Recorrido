import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:recorrido_rosario/features/map/providers/map_route_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'loads route segments, landmarks, and categorized service points',
    () async {
      final source = await rootBundle.loadString(
        'assets/data/geocompleto.geojson',
      );
      final data = parseMapRouteGeoJson(jsonDecode(source));

      expect(data.routeSegments.map((segment) => segment.length).toList(), [
        77,
        81,
        14,
      ]);
      expect(data.landmarks, hasLength(3));
      expect(data.services, hasLength(22));
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.police,
        ),
        hasLength(5),
      );
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.restroom,
        ),
        hasLength(5),
      );
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.medical,
        ),
        hasLength(2),
      );
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.food,
        ),
        hasLength(5),
      );
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.pharmacy,
        ),
        hasLength(4),
      );
      expect(
        data.services.where(
          (service) => service.category == MapServiceCategory.transport,
        ),
        hasLength(1),
      );
    },
  );

  test(
    'accepts valid routes while ignoring empty LineString features',
    () async {
      final source = await rootBundle.loadString(
        'assets/data/geocompleto.geojson',
      );
      final summary = validateMapRouteGeoJson(jsonDecode(source));

      expect(summary.$1, 3);
      expect(summary.$2, 172);
    },
  );
}
