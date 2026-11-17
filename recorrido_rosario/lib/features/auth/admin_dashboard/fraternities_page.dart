part of '../admin_dashboard_screen.dart';

class _FraternitiesPage extends StatelessWidget {
  const _FraternitiesPage();

  @override
  Widget build(BuildContext context) {
    return _AdminCrudPage(
      title: 'Fraternidades',
      table: 'fraternities',
      columns: const [
        'id',
        'event_id',
        'name',
        'number',
        'description',
        'dance_style',
        'status',
        'logo_url',
        'is_active',
      ],
      orderBy: 'number',
      titleColumn: 'name',
      subtitleColumns: const ['number', 'status'],
      fields: const [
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
        _AdminField('name', 'Nombre', _FieldKind.text, required: true),
        _AdminField(
          'number',
          'Número de fraternidad',
          _FieldKind.number,
          required: true,
        ),
        _AdminField('description', 'Descripción', _FieldKind.multiline),
        _AdminField('dance_style', 'Danza', _FieldKind.text, required: true),
        _AdminField(
          'status',
          'Estado del recorrido',
          _FieldKind.choice,
          required: true,
          choices: {
            'pending': 'Pendiente',
            'started': 'En recorrido',
            'halfway': 'Por llegar al palco',
            'finished': 'Recorrido terminado',
          },
          defaultValue: 'pending',
        ),
        _AdminField('logo_url', 'Logo de la fraternidad', _FieldKind.imageFile),
        _AdminField(
          'is_active',
          'Fraternidad habilitada',
          _FieldKind.boolean,
          defaultValue: true,
        ),
      ],
    );
  }
}
