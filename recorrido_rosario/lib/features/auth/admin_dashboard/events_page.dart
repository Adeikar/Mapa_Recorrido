part of '../admin_dashboard_screen.dart';

class _EventsPage extends StatelessWidget {
  const _EventsPage();

  @override
  Widget build(BuildContext context) {
    return _AdminCrudPage(
      title: 'Eventos',
      table: 'events',
      columns: const ['id', 'name', 'city', 'event_date', 'is_active'],
      orderBy: 'event_date',
      titleColumn: 'name',
      subtitleColumns: const ['city', 'event_date'],
      fields: const [
        _AdminField(
          'name',
          'Nombre del evento',
          _FieldKind.text,
          required: true,
        ),
        _AdminField('city', 'Ciudad', _FieldKind.text, required: true),
        _AdminField('event_date', 'Fecha', _FieldKind.date, required: true),
        _AdminField(
          'is_active',
          'Evento activo',
          _FieldKind.boolean,
          defaultValue: true,
        ),
      ],
    );
  }
}
