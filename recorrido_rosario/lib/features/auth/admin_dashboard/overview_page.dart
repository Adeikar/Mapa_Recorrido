part of '../admin_dashboard_screen.dart';

class _OverviewPage extends StatefulWidget {
  const _OverviewPage();

  @override
  State<_OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<_OverviewPage> {
  late Future<Map<String, dynamic>> _summary;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _summary = _loadSummary();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) return;
      setState(() {
        _summary = _loadSummary();
      });
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<Map<String, dynamic>> _loadSummary() async {
    final client = Supabase.instance.client;
    final events = await client.from('events').select('id,name,is_active');
    final fraternities = await client
        .from('fraternities')
        .select('id,status,is_active');
    final trackers = await client
        .from('trackers')
        .select(
          'id,user_id,fraternity_id,full_name,phone,is_active,'
          'fraternities(name,number)',
        );
    final locations = await client
        .from('locations')
        .select('tracker_id,updated_at,latitude,longitude')
        .order('updated_at', ascending: false)
        .limit(500);

    return {
      'events': events,
      'fraternities': fraternities,
      'trackers': trackers,
      'locations': locations,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summary,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _ErrorPanel(
            message: 'No se pudo cargar el resumen: ${snapshot.error}',
            onRetry: () => setState(() => _summary = _loadSummary()),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        final events = data['events'] as List;
        final fraternities = data['fraternities'] as List;
        final trackers = data['trackers'] as List;
        final locations = data['locations'] as List;
        final activeFraternities = fraternities
            .where((row) => row['is_active'] == true)
            .length;
        final activeTrackers = trackers
            .where((row) => row['is_active'] == true)
            .length;
        final latestLocationByTracker = <String, Map<String, dynamic>>{};
        for (final location in locations) {
          final trackerId = location['tracker_id']?.toString();
          if (trackerId != null) {
            latestLocationByTracker.putIfAbsent(trackerId, () => location);
          }
        }
        final now = DateTime.now();
        final onlineTrackers = trackers.where((tracker) {
          final location = latestLocationByTracker[tracker['id']?.toString()];
          final updatedAt = DateTime.tryParse(
            location?['updated_at']?.toString() ?? '',
          );
          return tracker['is_active'] == true &&
              updatedAt != null &&
              now.difference(updatedAt.toLocal()) <=
                  const Duration(seconds: 30);
        }).length;
        final inProgress = fraternities
            .where(
              (row) => row['is_active'] == true && row['status'] == 'started',
            )
            .length;
        final activeEvents = events.where((row) => row['is_active'] == true);

        return RefreshIndicator(
          onRefresh: () async {
            setState(() => _summary = _loadSummary());
            await _summary;
          },
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Control del evento',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                activeEvents.isEmpty
                    ? 'No hay un evento activo.'
                    : 'Evento activo: ${activeEvents.first['name']}',
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cardWidth = constraints.maxWidth < 560
                      ? constraints.maxWidth
                      : 240.0;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: _MetricCard(
                          label: 'Evento activo',
                          value: activeEvents.length,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _MetricCard(
                          label: 'Fraternidades activas',
                          value: activeFraternities,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _MetricCard(
                          label: 'Rastreadores activos',
                          value: activeTrackers,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _MetricCard(
                          label: 'Rastreadores en línea',
                          value: onlineTrackers,
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: _MetricCard(
                          label: 'En recorrido',
                          value: inProgress,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Última ubicación recibida',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                locations.isEmpty
                    ? 'Todavía no hay ubicaciones registradas.'
                    : _formatTimestamp(locations.first['updated_at']),
              ),
              const SizedBox(height: 24),
              Text(
                'Rastreadores asignados',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (trackers.isEmpty)
                const Text('Todavía no hay rastreadores asignados.')
              else
                for (final tracker in trackers)
                  _TrackerStatusCard(
                    tracker: tracker as Map<String, dynamic>,
                    latestLocation:
                        latestLocationByTracker[tracker['id']?.toString()],
                  ),
              const SizedBox(height: 16),
              const Text(
                'Las cuentas de acceso se crean manualmente en Supabase Auth; '
                'aquí se administran sus asignaciones.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackerStatusCard extends StatelessWidget {
  const _TrackerStatusCard({
    required this.tracker,
    required this.latestLocation,
  });

  final Map<String, dynamic> tracker;
  final Map<String, dynamic>? latestLocation;

  @override
  Widget build(BuildContext context) {
    final fraternity = tracker['fraternities'];
    final fraternityName = fraternity is Map
        ? fraternity['name']?.toString() ?? 'Fraternidad'
        : 'Sin fraternidad';
    final updatedAt = DateTime.tryParse(
      latestLocation?['updated_at']?.toString() ?? '',
    );
    final isOnline =
        tracker['is_active'] == true &&
        updatedAt != null &&
        DateTime.now().difference(updatedAt.toLocal()) <=
            const Duration(seconds: 30);
    final location = latestLocation;
    final coordinates = location == null
        ? 'Sin ubicación recibida'
        : '${location['latitude']}, ${location['longitude']}';
    final lastSeen = updatedAt == null
        ? ''
        : ' · ${_formatTimestamp(updatedAt.toIso8601String())}';

    return Card(
      child: ListTile(
        leading: Icon(
          isOnline ? Icons.location_on : Icons.location_off,
          color: isOnline
              ? AppColors.staffAccent
              : Theme.of(context).colorScheme.outline,
        ),
        title: Text(
          tracker['full_name']?.toString().trim().isNotEmpty == true
              ? tracker['full_name'].toString()
              : 'Rastreador sin nombre',
        ),
        subtitle: Text('$fraternityName · $coordinates$lastSeen'),
        trailing: Chip(
          label: Text(
            tracker['is_active'] != true
                ? 'Desactivado'
                : isOnline
                ? 'En línea'
                : 'Sin señal',
          ),
        ),
      ),
    );
  }
}
