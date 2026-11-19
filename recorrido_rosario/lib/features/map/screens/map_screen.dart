import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/fraternity_model.dart';
import '../../fraternities/providers/fraternities_provider.dart';
import '../providers/map_route_provider.dart';
import '../providers/tracker_locations_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({
    super.key,
    this.fraternityToShow,
    this.serviceToShow,
    this.showHeader = true,
  });

  final FraternityModel? fraternityToShow;
  final MapServiceLocation? serviceToShow;
  final bool showHeader;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  String? _selectedLandmark;
  String? _selectedServiceId;
  final Set<MapServiceCategory> _selectedServiceCategories = {};

  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final fraternity = widget.fraternityToShow;
    if (fraternity != null && fraternity.id != oldWidget.fraternityToShow?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!_isTrackingStatus(fraternity.status)) return;

        final locations = ref.read(trackerLocationsProvider).valueOrNull ?? [];
        for (final location in locations) {
          if (location.fraternityId == fraternity.id) {
            _mapController.move(location.point, 16);
            break;
          }
        }
      });
    }

    final service = widget.serviceToShow;
    if (service != null && service.id != oldWidget.serviceToShow?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        setState(() {
          _selectedServiceCategories.add(service.category);
          _selectedServiceId = service.id;
        });
        _mapController.move(service.point, 17);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeColor = isDark ? AppColors.publicAccent : AppColors.publicGreen;
    final mapSurface = isDark
        ? AppColors.publicSurfaceDark
        : AppColors.publicSurfaceLight;
    final mapForeground = isDark
        ? AppColors.publicTextDark
        : AppColors.publicTextLight;
    final mapMuted = isDark
        ? AppColors.publicMutedDark
        : AppColors.publicMutedLight;
    final fraternitiesAsync = ref.watch(fraternitiesProvider);
    final routeAsync = ref.watch(mapRouteProvider);
    final trackerLocationsAsync = ref.watch(trackerLocationsProvider);
    final route = routeAsync.valueOrNull;
    final locationsByFraternity = <String, TrackerLocation>{};
    for (final location in trackerLocationsAsync.valueOrNull ?? []) {
      locationsByFraternity.putIfAbsent(location.fraternityId, () => location);
    }

    // Coordenadas iniciales de Viacha
    final initialCenter = const LatLng(-16.6528, -68.3006);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.publicCanvasDark
          : AppColors.publicCanvasLight,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            key: ValueKey(route != null),
            options: MapOptions(
              initialCenter: initialCenter,
              initialZoom: 15.5,
              maxZoom: 18.0,
              minZoom: 13.0,
              initialCameraFit: route == null
                  ? null
                  : CameraFit.bounds(
                      bounds: LatLngBounds.fromPoints(
                        route.routeSegments
                            .expand((segment) => segment)
                            .toList(),
                      ),
                      padding: widget.showHeader
                          ? const EdgeInsets.fromLTRB(36, 112, 36, 144)
                          : const EdgeInsets.all(32),
                      maxZoom: 16,
                      minZoom: 13,
                    ),
            ),
            children: [
              if (isDark)
                ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    0.17,
                    0.03,
                    0.01,
                    0,
                    6,
                    0.03,
                    0.25,
                    0.03,
                    0,
                    8,
                    0.01,
                    0.04,
                    0.15,
                    0,
                    5,
                    0,
                    0,
                    0,
                    1,
                    0,
                  ]),
                  child: TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.viacha.entrada_app',
                  ),
                )
              else
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.viacha.entrada_app',
                ),

              // 2. Recorrido y puntos de referencia del GeoJSON
              routeAsync.when(
                data: (route) => PolylineLayer(
                  polylines: [
                    for (final segment in route.routeSegments) ...[
                      Polyline(
                        points: segment,
                        color: routeColor.withValues(alpha: 0.28),
                        strokeWidth: 10,
                      ),
                      Polyline(
                        points: segment,
                        color: routeColor,
                        strokeWidth: 4.5,
                      ),
                    ],
                  ],
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
              routeAsync.when(
                data: (route) => MarkerLayer(
                  markers: route.landmarks.map((landmark) {
                    final isStart = landmark.name.toLowerCase().contains(
                      'concentración',
                    );
                    final isSelected = _selectedLandmark == landmark.name;
                    return Marker(
                      key: ValueKey(landmark.name),
                      point: landmark.point,
                      width: isSelected ? 174 : 48,
                      height: 48,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedLandmark = isSelected
                                ? null
                                : landmark.name;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: mapSurface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: routeColor.withValues(alpha: 0.9),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black38,
                                blurRadius: 12,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isStart
                                    ? Icons.flag_rounded
                                    : Icons.place_rounded,
                                color: routeColor,
                                size: 22,
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    landmark.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: mapForeground,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                loading: () => const MarkerLayer(markers: []),
                error: (_, __) => const MarkerLayer(markers: []),
              ),
              routeAsync.when(
                data: (route) => MarkerLayer(
                  markers: route.services
                      .where(
                        (service) => _selectedServiceCategories.contains(
                          service.category,
                        ),
                      )
                      .map(_buildServiceMarker)
                      .toList(),
                ),
                loading: () => const MarkerLayer(markers: []),
                error: (_, __) => const MarkerLayer(markers: []),
              ),

              // 3. Capa de Marcadores en Tiempo Real
              fraternitiesAsync.when(
                data: (fraternities) {
                  final markers = fraternities
                      .where(
                        (fraternity) => _isTrackingStatus(fraternity.status),
                      )
                      .map((fraternity) {
                        final liveLocation =
                            locationsByFraternity[fraternity.id];
                        if (liveLocation == null) return null;

                        return Marker(
                          point: liveLocation.point,
                          width: 55,
                          height: 55,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF34D399),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF34D399,
                                  ).withValues(alpha: 0.4),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: fraternity.logoUrl != null
                                    ? Image.network(
                                        fraternity.logoUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                              Icons.groups,
                                              color: Color(0xFF34D399),
                                            ),
                                      )
                                    : const Icon(
                                        Icons.groups,
                                        color: Color(0xFF34D399),
                                        size: 28,
                                      ),
                              ),
                            ),
                          ),
                        );
                      })
                      .whereType<Marker>()
                      .toList();

                  return MarkerLayer(markers: markers);
                },
                loading: () => const MarkerLayer(markers: []),
                error: (err, stack) => const MarkerLayer(markers: []),
              ),
            ],
          ),

          routeAsync.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (error, _) => Positioned(
              top: 8,
              left: 16,
              right: 16,
              child: SafeArea(
                child: Material(
                  color: Colors.red.shade900,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'No se pudo cargar el recorrido: $error',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
          trackerLocationsAsync.when(
            data: (_) => const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (error, _) => Positioned(
              bottom: widget.showHeader ? 88 : 16,
              left: 16,
              right: 16,
              child: Material(
                color: Colors.red.shade900,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'No se pudieron cargar las ubicaciones: $error',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),

          // Header Superior (Viacha En Vivo)
          if (widget.showHeader)
            SafeArea(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: mapSurface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? Colors.white10
                            : AppColors.publicBorderLight,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black38,
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF34D399),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.church,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Viacha EN VIVO',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: mapForeground,
                              ),
                            ),
                            Text(
                              'Entrada de Viacha • Bolivia',
                              style: TextStyle(fontSize: 11, color: mapMuted),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.publicGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'EN VIVO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.publicGreen,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: MapServiceCategory.values.map((category) {
                        final isSelected = _selectedServiceCategories.contains(
                          category,
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FilterChip(
                            selected: isSelected,
                            showCheckmark: false,
                            avatar: Icon(
                              _serviceCategoryIcon(category),
                              size: 18,
                              color: isSelected
                                  ? Colors.white
                                  : _serviceCategoryColor(category),
                            ),
                            label: Text(_serviceCategoryLabel(category)),
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : mapForeground,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            backgroundColor: mapSurface.withValues(alpha: 0.96),
                            selectedColor: _serviceCategoryColor(category),
                            side: BorderSide(
                              color: isSelected
                                  ? _serviceCategoryColor(category)
                                  : isDark
                                  ? Colors.white24
                                  : AppColors.publicBorderLight,
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedServiceCategories.add(category);
                                } else {
                                  _selectedServiceCategories.remove(category);
                                  _selectedServiceId = null;
                                }
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  bool _isTrackingStatus(String status) {
    final normalizedStatus = status.toLowerCase();
    return normalizedStatus == 'started' || normalizedStatus == 'halfway';
  }

  Marker _buildServiceMarker(MapServiceLocation service) {
    final isSelected = _selectedServiceId == service.id;
    final color = _serviceCategoryColor(service.category);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final markerSurface = isDark
        ? AppColors.publicSurfaceDark
        : AppColors.publicSurfaceLight;
    final markerForeground = isDark
        ? AppColors.publicTextDark
        : AppColors.publicTextLight;

    return Marker(
      key: ValueKey('service-${service.id}'),
      point: service.point,
      width: isSelected ? 180 : 44,
      height: isSelected ? 82 : 50,
      alignment: Alignment.bottomCenter,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedServiceId = isSelected ? null : service.id;
          });
        },
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            Positioned(
              bottom: 0,
              child: SizedBox(
                width: 42,
                height: 46,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    Icon(Icons.location_on, size: 44, color: color),
                    Positioned(
                      top: 6,
                      child: Icon(
                        _serviceCategoryIcon(service.category),
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isSelected)
              Positioned(
                left: 0,
                right: 0,
                bottom: 50,
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 170),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: markerSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black38,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      service.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: markerForeground,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _serviceCategoryIcon(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => Icons.local_police_rounded,
      MapServiceCategory.restroom => Icons.wc_rounded,
      MapServiceCategory.medical => Icons.medical_services_rounded,
      MapServiceCategory.food => Icons.restaurant_rounded,
      MapServiceCategory.pharmacy => Icons.local_pharmacy_rounded,
      MapServiceCategory.transport => Icons.directions_bus_rounded,
    };
  }

  Color _serviceCategoryColor(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => const Color(0xFF3B82F6),
      MapServiceCategory.restroom => const Color(0xFF14B8A6),
      MapServiceCategory.medical => const Color(0xFFEF4444),
      MapServiceCategory.food => const Color(0xFFF97316),
      MapServiceCategory.pharmacy => const Color(0xFF8B5CF6),
      MapServiceCategory.transport => const Color(0xFFEAB308),
    };
  }

  String _serviceCategoryLabel(MapServiceCategory category) {
    return switch (category) {
      MapServiceCategory.police => 'Policía',
      MapServiceCategory.restroom => 'Baños',
      MapServiceCategory.medical => 'Médicos',
      MapServiceCategory.food => 'Comida',
      MapServiceCategory.pharmacy => 'Farmacia',
      MapServiceCategory.transport => 'Transporte',
    };
  }
}
