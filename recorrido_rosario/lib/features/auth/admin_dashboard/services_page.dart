part of '../admin_dashboard_screen.dart';

class _ServicesPage extends StatefulWidget {
  const _ServicesPage();

  @override
  State<_ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<_ServicesPage> {
  bool _isImporting = false;

  Future<void> _importLocalServices() async {
    setState(() => _isImporting = true);
    try {
      final client = Supabase.instance.client;
      final event = await client
          .from('events')
          .select('id')
          .eq('is_active', true)
          .maybeSingle();
      if (event == null) {
        throw StateError(
          'Crea o activa un evento antes de importar servicios.',
        );
      }

      final eventId = event['id'];
      final existing = await client
          .from('services')
          .select('id')
          .eq('event_id', eventId)
          .limit(1);
      if (existing.isNotEmpty) {
        throw StateError(
          'El evento ya tiene servicios. No se importaron duplicados.',
        );
      }

      final source = await rootBundle.loadString(
        'assets/data/geocompleto.geojson',
      );
      final route = parseMapRouteGeoJson(jsonDecode(source));
      final rows = route.services
          .map(
            (service) => {
              'event_id': eventId,
              'type': service.category.name,
              'name': service.name,
              'latitude': service.point.latitude,
              'longitude': service.point.longitude,
              'is_active': true,
            },
          )
          .toList();
      if (rows.isEmpty) {
        throw StateError(
          'El archivo local no contiene servicios para importar.',
        );
      }

      await client.from('services').insert(rows);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Se importaron ${rows.length} servicios.')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudieron importar los servicios: $error'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _isImporting ? null : _importLocalServices,
              icon: const Icon(Icons.file_download_outlined),
              label: Text(
                _isImporting ? 'Importando…' : 'Importar servicios iniciales',
              ),
            ),
          ),
        ),
        const Expanded(
          child: _AdminCrudPage(
            title: 'Servicios',
            table: 'services',
            columns: [
              'id',
              'event_id',
              'type',
              'name',
              'latitude',
              'longitude',
              'description',
              'is_active',
            ],
            orderBy: 'name',
            titleColumn: 'name',
            subtitleColumns: ['type', 'latitude', 'longitude'],
            fields: [
              _AdminField(
                'event_id',
                'Evento',
                _FieldKind.choice,
                required: true,
                choiceTable: 'events',
                choiceValue: 'id',
                choiceLabel: 'name',
                choiceActiveOnly: true,
              ),
              _AdminField(
                'type',
                'Categoría',
                _FieldKind.choice,
                required: true,
                choices: {
                  'police': 'Policía',
                  'restroom': 'Baños',
                  'medical': 'Atención médica',
                  'food': 'Comida',
                  'pharmacy': 'Farmacia',
                  'transport': 'Transporte',
                },
              ),
              _AdminField('name', 'Nombre', _FieldKind.text, required: true),
              _AdminField(
                'latitude',
                'Latitud',
                _FieldKind.number,
                required: true,
              ),
              _AdminField(
                'longitude',
                'Longitud',
                _FieldKind.number,
                required: true,
              ),
              _AdminField('description', 'Descripción', _FieldKind.multiline),
              _AdminField(
                'is_active',
                'Servicio habilitado',
                _FieldKind.boolean,
                defaultValue: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
