part of '../admin_dashboard_screen.dart';

enum _FieldKind { text, multiline, number, date, boolean, choice }

class _AdminField {
  const _AdminField(
    this.name,
    this.label,
    this.kind, {
    this.required = false,
    this.defaultValue,
    this.choices = const {},
    this.choiceTable,
    this.choiceValue,
    this.choiceLabel,
    this.choiceActiveOnly = false,
  });

  final String name;
  final String label;
  final _FieldKind kind;
  final bool required;
  final Object? defaultValue;
  final Map<String, String> choices;
  final String? choiceTable;
  final String? choiceValue;
  final String? choiceLabel;
  final bool choiceActiveOnly;
}

class _AdminCrudPage extends StatefulWidget {
  const _AdminCrudPage({
    required this.title,
    required this.table,
    required this.columns,
    required this.orderBy,
    required this.titleColumn,
    required this.subtitleColumns,
    required this.fields,
  });

  final String title;
  final String table;
  final List<String> columns;
  final String orderBy;
  final String titleColumn;
  final List<String> subtitleColumns;
  final List<_AdminField> fields;

  @override
  State<_AdminCrudPage> createState() => _AdminCrudPageState();
}

class _AdminCrudPageState extends State<_AdminCrudPage> {
  List<Map<String, dynamic>> _rows = [];
  Map<String, List<Map<String, String>>> _choices = {};
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final rows = await client
          .from(widget.table)
          .select(widget.columns.join(','))
          .order(widget.orderBy);
      final choices = <String, List<Map<String, String>>>{};
      for (final field in widget.fields) {
        if (field.choiceTable == null) continue;
        var query = client
            .from(field.choiceTable!)
            .select('${field.choiceValue},${field.choiceLabel}');
        if (field.choiceActiveOnly) query = query.eq('is_active', true);
        final values = await query.order(field.choiceLabel!);
        choices[field.name] = values
            .map(
              (row) => {
                'value': row[field.choiceValue].toString(),
                'label': row[field.choiceLabel].toString(),
              },
            )
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _rows = rows.cast<Map<String, dynamic>>();
        _choices = choices;
        _isLoading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  String _subtitle(Map<String, dynamic> row) {
    return widget.subtitleColumns
        .map((column) {
          final value = row[column]?.toString();
          if (widget.table == 'fraternities' && column == 'status') {
            return _fraternityStatusLabel(value);
          }
          return value;
        })
        .where((value) => value != null && value.isNotEmpty)
        .join(' · ');
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final formKey = GlobalKey<FormState>();
    final controllers = <String, TextEditingController>{};
    final values = <String, Object?>{};

    for (final field in widget.fields) {
      final current = row?[field.name] ?? field.defaultValue;
      if (field.kind == _FieldKind.boolean || field.kind == _FieldKind.choice) {
        values[field.name] = current?.toString();
      } else {
        controllers[field.name] = TextEditingController(
          text: current == null ? '' : _fieldText(field, current),
        );
      }
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(row == null ? 'Crear ${widget.title}' : 'Editar'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final field in widget.fields) ...[
                      if (field.kind == _FieldKind.boolean)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(field.label),
                          value:
                              values[field.name] == true ||
                              values[field.name] == 'true',
                          onChanged: (value) => setDialogState(
                            () => values[field.name] = value.toString(),
                          ),
                        )
                      else if (field.kind == _FieldKind.choice)
                        _choiceField(field, values, setDialogState)
                      else
                        TextFormField(
                          controller: controllers[field.name],
                          keyboardType: field.kind == _FieldKind.number
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                )
                              : field.kind == _FieldKind.date
                              ? TextInputType.datetime
                              : TextInputType.text,
                          maxLines: field.kind == _FieldKind.multiline ? 3 : 1,
                          decoration: InputDecoration(
                            labelText: field.label,
                            helperText: field.kind == _FieldKind.date
                                ? 'Formato: AAAA-MM-DD'
                                : null,
                          ),
                          validator: (value) {
                            if (field.required &&
                                (value == null || value.trim().isEmpty)) {
                              return 'Este campo es obligatorio.';
                            }
                            if (field.kind == _FieldKind.number &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                num.tryParse(value.trim()) == null) {
                              return 'Ingresa un número válido.';
                            }
                            if (value != null && value.trim().isNotEmpty) {
                              final numericValue = num.tryParse(value.trim());
                              if (field.name == 'latitude' &&
                                  numericValue != null &&
                                  (numericValue < -90 || numericValue > 90)) {
                                return 'La latitud debe estar entre -90 y 90.';
                              }
                              if (field.name == 'longitude' &&
                                  numericValue != null &&
                                  (numericValue < -180 || numericValue > 180)) {
                                return 'La longitud debe estar entre -180 y 180.';
                              }
                              if (field.name == 'user_id' &&
                                  !RegExp(
                                    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
                                  ).hasMatch(value.trim())) {
                                return 'Ingresa el UUID válido de Supabase Auth.';
                              }
                            }
                            if (field.kind == _FieldKind.date &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                DateTime.tryParse(value.trim()) == null) {
                              return 'Usa una fecha válida AAAA-MM-DD.';
                            }
                            return null;
                          },
                        ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final payload = <String, dynamic>{};
      for (final field in widget.fields) {
        if (field.kind == _FieldKind.boolean) {
          payload[field.name] =
              values[field.name] == true || values[field.name] == 'true';
        } else if (field.kind == _FieldKind.choice) {
          payload[field.name] = values[field.name];
        } else {
          final text = controllers[field.name]!.text.trim();
          if (text.isEmpty) {
            payload[field.name] = null;
          } else if (field.kind == _FieldKind.number) {
            payload[field.name] = num.parse(text);
          } else {
            payload[field.name] = text;
          }
        }
      }

      try {
        final query = Supabase.instance.client.from(widget.table);
        if (row == null) {
          await query.insert(payload);
        } else {
          await query.update(payload).eq('id', row['id']);
        }
        await _load();
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('No se pudo guardar: $error')));
        }
      }
    }

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: const Text(
          'Solo se eliminarán registros sin actividad relacionada. '
          'Los registros usados deben desactivarse.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await Supabase.instance.client.rpc(
        'admin_delete_unused_record',
        params: {'target_table': widget.table, 'target_id': row['id']},
      );
      await _load();
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('No se pudo eliminar: $error')));
      }
    }
  }

  Widget _choiceField(
    _AdminField field,
    Map<String, Object?> values,
    StateSetter setDialogState,
  ) {
    final options = field.choices.isNotEmpty
        ? field.choices.entries
              .map((entry) => {'value': entry.key, 'label': entry.value})
              .toList()
        : _choices[field.name] ?? [];
    final selected = values[field.name]?.toString();
    return DropdownButtonFormField<String>(
      value: options.any((option) => option['value'] == selected)
          ? selected
          : null,
      decoration: InputDecoration(labelText: field.label),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option['value'],
            child: Text(option['label'] ?? ''),
          ),
      ],
      validator: field.required && options.isNotEmpty
          ? (value) => value == null ? 'Selecciona una opción.' : null
          : null,
      onChanged: (value) {
        setDialogState(() => values[field.name] = value);
      },
    );
  }

  String _fieldText(_AdminField field, Object value) {
    if (field.kind == _FieldKind.date) {
      return value.toString().split('T').first;
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _ErrorPanel(
        message: 'No se pudo cargar ${widget.title.toLowerCase()}: $_error',
        onRetry: _load,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: 'Actualizar',
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
              FilledButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: const Text('Agregar'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _rows.isEmpty
              ? Center(child: Text('No hay registros de ${widget.title}.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _rows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    final active = row['is_active'];
                    return Card(
                      child: ListTile(
                        title: Text(
                          row[widget.titleColumn]?.toString() ??
                              'Registro sin nombre',
                        ),
                        subtitle: Text(_subtitle(row)),
                        leading: active is bool
                            ? Icon(
                                active
                                    ? Icons.check_circle_outline
                                    : Icons.pause_circle_outline,
                                color: active ? Colors.green : Colors.grey,
                              )
                            : null,
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Editar',
                              onPressed: () => _edit(row),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Eliminar si no tiene actividad',
                              onPressed: () => _delete(row),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
