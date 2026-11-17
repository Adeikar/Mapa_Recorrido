part of '../admin_dashboard_screen.dart';

class _TrackersPage extends StatelessWidget {
  const _TrackersPage();

  @override
  Widget build(BuildContext context) {
    return _AdminCrudPage(
      title: 'Rastreadores',
      table: 'trackers',
      columns: const [
        'id',
        'fraternity_id',
        'full_name',
        'phone',
        'is_active',
        'created_at',
      ],
      orderBy: 'created_at',
      titleColumn: 'full_name',
      subtitleColumns: const ['phone', 'fraternity_id'],
      fields: const [
        _AdminField(
          'account_email',
          'Correo de la cuenta de acceso',
          _FieldKind.authEmail,
          required: true,
        ),
        _AdminField(
          'fraternity_id',
          'Fraternidad asignada',
          _FieldKind.choice,
          required: true,
          choiceTable: 'fraternities',
          choiceValue: 'id',
          choiceLabel: 'name',
          choiceActiveOnly: true,
        ),
        _AdminField(
          'full_name',
          'Nombre completo',
          _FieldKind.text,
          required: true,
        ),
        _AdminField('phone', 'Teléfono', _FieldKind.text),
        _AdminField(
          'is_active',
          'Rastreador habilitado',
          _FieldKind.boolean,
          defaultValue: true,
        ),
      ],
    );
  }
}
