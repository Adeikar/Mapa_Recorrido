part of '../admin_dashboard_screen.dart';

class _RoutesPage extends StatefulWidget {
  const _RoutesPage();

  @override
  State<_RoutesPage> createState() => _RoutesPageState();
}

class _RoutesPageState extends State<_RoutesPage> {
  List<Map<String, dynamic>> _events = [];
  List<Map<String, dynamic>> _versions = [];
  String? _selectedEventId;
  Map<String, dynamic>? _pendingRoute;
  String? _fileName;
  int _segments = 0;
  int _pointCount = 0;
  Object? _error;
  bool _loading = true;
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await Supabase.instance.client
          .from('events')
          .select('id,name,is_active,route_geojson')
          .order('event_date', ascending: false);
      final events = rows.cast<Map<String, dynamic>>();
      final activeEvents = events.where((event) => event['is_active'] == true);
      final selected =
          _selectedEventId != null &&
              events.any((event) => event['id'] == _selectedEventId)
          ? _selectedEventId
          : activeEvents.firstOrNull?['id']?.toString() ??
                events.firstOrNull?['id']?.toString();
      if (!mounted) return;
      setState(() {
        _events = events;
        _selectedEventId = selected;
        _loading = false;
      });
      await _loadVersions();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadVersions() async {
    final eventId = _selectedEventId;
    if (eventId == null) {
      if (mounted) setState(() => _versions = []);
      return;
    }
    try {
      final rows = await Supabase.instance.client
          .from('route_versions')
          .select('id,route_geojson,created_at')
          .eq('event_id', eventId)
          .order('created_at', ascending: false)
          .limit(10);
      if (mounted) {
        setState(() => _versions = rows.cast<Map<String, dynamic>>());
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _pickRoute() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['geojson', 'json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) {
        throw const FormatException('No se pudo leer el archivo seleccionado.');
      }
      final decoded = jsonDecode(utf8.decode(bytes));
      final summary = _validateRoute(decoded);
      parseMapRouteGeoJson(decoded);
      if (!mounted) return;
      setState(() {
        _pendingRoute = decoded as Map<String, dynamic>;
        _fileName = file.name;
        _segments = summary.$1;
        _pointCount = summary.$2;
        _error = null;
      });
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  (int, int) _validateRoute(Object? decoded) {
    if (decoded is! Map<String, dynamic> ||
        decoded['type'] != 'FeatureCollection' ||
        decoded['features'] is! List) {
      throw const FormatException(
        'El archivo debe ser un GeoJSON FeatureCollection.',
      );
    }
    var segmentCount = 0;
    var points = 0;
    for (final feature in decoded['features'] as List) {
      if (feature is! Map<String, dynamic>) {
        throw const FormatException(
          'El GeoJSON contiene una feature inválida.',
        );
      }
      final geometry = feature['geometry'];
      if (geometry is! Map<String, dynamic> ||
          geometry['type'] != 'LineString') {
        continue;
      }
      final coordinates = geometry['coordinates'];
      if (coordinates is! List || coordinates.length < 2) {
        throw const FormatException(
          'Cada tramo LineString debe tener al menos dos coordenadas.',
        );
      }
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
      segmentCount++;
      points += coordinates.length;
    }
    if (segmentCount == 0) {
      throw const FormatException('No se encontró ningún tramo LineString.');
    }
    return (segmentCount, points);
  }

  Future<void> _publish(Map<String, dynamic> route) async {
    final eventId = _selectedEventId;
    if (eventId == null) return;
    setState(() => _publishing = true);
    try {
      await Supabase.instance.client.rpc(
        'admin_publish_route',
        params: {'target_event_id': eventId, 'new_route': route},
      );
      if (!mounted) return;
      setState(() {
        _pendingRoute = null;
        _fileName = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ruta publicada correctamente.')),
      );
      await _loadEvents();
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _previewRoute() async {
    final route = _pendingRoute;
    if (route == null) return;
    final data = parseMapRouteGeoJson(route);
    final points = data.routeSegments.expand((segment) => segment).toList();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vista previa de la ruta'),
        content: SizedBox(
          width: 720,
          height: 480,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: points.first,
              initialZoom: 14,
              initialCameraFit: CameraFit.bounds(
                bounds: LatLngBounds.fromPoints(points),
                padding: const EdgeInsets.all(32),
                maxZoom: 16,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.viacha.entrada_app',
              ),
              PolylineLayer(
                polylines: [
                  for (final segment in data.routeSegments)
                    Polyline(
                      points: segment,
                      color: const Color(0xFF0097A7),
                      strokeWidth: 5,
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _events.isEmpty) {
      return _ErrorPanel(
        message: 'No se pudieron cargar las rutas: $_error',
        onRetry: _loadEvents,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Rutas del evento',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        if (_events.isEmpty)
          const Text('Primero crea un evento en la sección Eventos.')
        else ...[
          DropdownButtonFormField<String>(
            value: _selectedEventId,
            decoration: const InputDecoration(labelText: 'Evento'),
            items: [
              for (final event in _events)
                DropdownMenuItem(
                  value: event['id'].toString(),
                  child: Text(
                    '${event['name']}${event['is_active'] == true ? ' (activo)' : ''}',
                  ),
                ),
            ],
            onChanged: (value) {
              setState(() {
                _selectedEventId = value;
                _pendingRoute = null;
              });
              _loadVersions();
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickRoute,
            icon: const Icon(Icons.upload_file),
            label: Text(_fileName ?? 'Seleccionar archivo GeoJSON'),
          ),
          if (_pendingRoute != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.route),
                title: Text(_fileName ?? 'GeoJSON listo'),
                subtitle: Text('$_segments tramos · $_pointCount coordenadas'),
                trailing: Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _previewRoute,
                      child: const Text('Previsualizar'),
                    ),
                    FilledButton(
                      onPressed: _publishing
                          ? null
                          : () => _publish(_pendingRoute!),
                      child: _publishing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Publicar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              'Error: $_error',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 28),
          Text(
            'Versiones anteriores',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (_versions.isEmpty)
            const Text('Todavía no hay versiones guardadas.')
          else
            for (final version in _versions)
              Card(
                child: ListTile(
                  title: Text(_formatTimestamp(version['created_at'])),
                  subtitle: const Text('GeoJSON publicado'),
                  trailing: TextButton(
                    onPressed: _publishing
                        ? null
                        : () => _publish(
                            Map<String, dynamic>.from(
                              version['route_geojson'] as Map,
                            ),
                          ),
                    child: const Text('Restaurar'),
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
