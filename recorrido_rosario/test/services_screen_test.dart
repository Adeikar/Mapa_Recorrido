import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:recorrido_rosario/features/map/providers/map_route_provider.dart';
import 'package:recorrido_rosario/features/map/screens/services_screen.dart';

void main() {
  testWidgets('selecting a service notifies the map navigation callback', (
    tester,
  ) async {
    const service = MapServiceLocation(
      id: 'pharmacy-1',
      point: LatLng(-16.65, -68.30),
      name: 'Farmacia Central',
      category: MapServiceCategory.pharmacy,
    );
    MapServiceLocation? selectedService;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mapRouteProvider.overrideWith(
            (ref) => Stream.value(
              const MapRouteData(
                routeSegments: [],
                landmarks: [],
                services: [service],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          home: ServicesScreen(
            onServiceSelected: (service) {
              selectedService = service;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Farmacia Central'));

    expect(selectedService?.id, service.id);
  });
}
