import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../data/models/fraternity_model.dart';
import '../../fraternities/providers/fraternities_provider.dart';
import '../providers/map_route_provider.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.fraternityToShow,});

  final FraternityModel? fraternityToShow;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  String? _selectedLandmark;

  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant MapScreen oldWidget){
    super.didUpdateWidget(oldWidget);

    final fraternity = widget.fraternityToShow;

    if(fraternity ==null ||
        fraternity.id == oldWidget.fraternityToShow?.id) {
      return;    
    }
      WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final latitude = fraternity.latitude;
      final longitude = fraternity.longitude;

      if (latitude == null || longitude == null) return;

      // Mueve la cámara a las coordenadas guardadas de esta fraternidad.
      _mapController.move(
        LatLng(latitude, longitude),
        16,
      );
    });
  }
  Widget build(BuildContext context) {
    final fraternitiesAsync = ref.watch(fraternitiesProvider);
    final routeAsync = ref.watch(mapRouteProvider);
    final route = routeAsync.valueOrNull;


    // Coordenadas iniciales de Viacha
    final initialCenter = const LatLng(-16.6528, -68.3006);

    return Scaffold(
      backgroundColor: const Color(0xFF111622),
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
                      bounds: LatLngBounds.fromPoints(route.routePoints),
                      padding: const EdgeInsets.fromLTRB(36, 112, 36, 144),
                      maxZoom: 16,
                      minZoom: 13,
                    ),
            ),
            children: [
              ColorFiltered(
                colorFilter: const ColorFilter.matrix([
                  0.12, 0, 0, 0, 18,
                  0, 0.17, 0, 0, 22,
                  0, 0, 0.27, 0, 35,
                  0, 0, 0, 1, 0,
                ]),
                child: TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.viacha.entrada_app',
                ),
              ),

              // 2. Recorrido y puntos de referencia del GeoJSON
              routeAsync.when(
                data: (route) => PolylineLayer(
                  polylines: [
                    Polyline(
                      points: route.routePoints,
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
                      strokeWidth: 10,
                    ),
                    Polyline(
                      points: route.routePoints,
                      color: const Color(0xFF00E5FF),
                      strokeWidth: 4.5,
                    ),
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
                            color: const Color(0xFF1E2538),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFF00E5FF)
                                  .withValues(alpha: 0.9),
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
                                color: const Color(0xFF00E5FF),
                                size: 22,
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    landmark.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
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

              // 3. Capa de Marcadores en Tiempo Real
              fraternitiesAsync.when(
                data: (fraternities) {
                  final markers = fraternities.map((fraternity) {
                    // Extraemos las coordenadas del modelo (ajustadas a nulos con valores por defecto)
                    final lat = fraternity.latitude ?? -16.6528;
                    final lng = fraternity.longitude ?? -68.3006;

                    return Marker(
                      point: LatLng(lat, lng),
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
                                    errorBuilder: (_, __, ___) => const Icon(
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
                  }).toList();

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

          // Header Superior (Viacha En Vivo)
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
                    color: const Color(0xFF1E2538).withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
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
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Viacha EN VIVO',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Entrada de Viacha • Bolivia',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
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
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'EN VIVO',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Card Inferior de Fraternidad Detallada
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: fraternitiesAsync.when(
              data: (fraternities) {
                if (fraternities.isEmpty) {
                  return _buildInfoPanel(
                    icon: Icons.groups_2_rounded,
                    title: 'Aún no hay fraternidades',
                    message: 'El recorrido ya está disponible en el mapa.',
                  );
                }

                final currentFraternity = fraternities.first;
                return _buildFraternityCard(context, currentFraternity);
              },
              loading: () => _buildInfoPanel(
                icon: Icons.sync_rounded,
                title: 'Cargando fraternidades',
                message: 'Un momento, estamos actualizando la información.',
                showProgress: true,
              ),
              error: (error, stack) => _buildInfoPanel(
                icon: Icons.cloud_off_rounded,
                title: 'No se pudieron cargar',
                message: 'Revisa tu conexión e inténtalo nuevamente.',
                isError: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPanel({
    required IconData icon,
    required String title,
    required String message,
    bool showProgress = false,
    bool isError = false,
  }) {
    final accentColor = isError ? Colors.redAccent : const Color(0xFF34D399);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2538),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: showProgress
                ? Padding(
                    padding: const EdgeInsets.all(11),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: accentColor,
                    ),
                  )
                : Icon(icon, color: accentColor, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFraternityCard(
    BuildContext context,
    FraternityModel fraternity,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2538),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'N°${fraternity.number}',
                  style: const TextStyle(
                    color: Color(0xFF34D399),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fraternity.name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fraternity.description ?? 'Sin descripción adicional',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.radio_button_checked,
                    color: Colors.greenAccent,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Estado: ${fraternity.status.toUpperCase()}',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF34D399),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () {
                if (fraternity.latitude == null || fraternity.longitude == null ) {
                  return;
                }

                _mapController.move(
                  LatLng(fraternity.latitude!, fraternity.longitude!),
                  16,
                );
              },
              icon: const Icon(Icons.explore_outlined, size: 20),
              label: const Text(
                'Seguir fraternidad',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
