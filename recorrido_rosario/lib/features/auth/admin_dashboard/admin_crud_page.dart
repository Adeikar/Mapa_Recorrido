part of '../admin_dashboard_screen.dart';

enum _FieldKind {
  text,
  multiline,
  number,
  date,
  boolean,
  choice,
  authEmail,
  imageFile,
}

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

  bool _requiresLettersOnly(_AdminField field) {
    return field.name == 'full_name' ||
        field.name == 'dance_style' ||
        (field.name == 'name' &&
            (widget.table == 'fraternities' || widget.table == 'events')) ||
        (widget.table == 'events' && field.name == 'city');
  }

  List<TextInputFormatter>? _inputFormatters(_AdminField field) {
    if (field.name == 'phone' || field.name == 'number') {
      return [FilteringTextInputFormatter.digitsOnly];
    }
    if (_requiresLettersOnly(field)) {
      return [
        FilteringTextInputFormatter.allow(
          RegExp(r"[\p{L}\p{M} '\u2019.-]", unicode: true),
        ),
      ];
    }
    return null;
  }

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
          if (widget.table == 'trackers' &&
              column == 'fraternity_id' &&
              value == null) {
            return 'Sin fraternidad asignada';
          }
          if (widget.table == 'fraternities' && column == 'status') {
            return _fraternityStatusLabel(value);
          }
          final field = widget.fields
              .where((field) => field.name == column)
              .firstOrNull;
          if (field?.kind == _FieldKind.choice && value != null) {
            final options = field!.choices.isNotEmpty
                ? field.choices.entries
                      .map(
                        (entry) => {'value': entry.key, 'label': entry.value},
                      )
                      .toList()
                : _choices[field.name] ?? [];
            return options
                    .where((option) => option['value'] == value)
                    .map((option) => option['label'])
                    .firstOrNull ??
                'Sin asignar';
          }
          return value;
        })
        .where((value) => value != null && value.isNotEmpty)
        .join(' · ');
  }

  Future<String?> _validateBusinessRules(
    SupabaseClient client,
    Map<String, dynamic> payload,
    Map<String, dynamic>? row,
  ) async {
    if (widget.table == 'events' && payload['is_active'] == true) {
      final events = await client
          .from('events')
          .select('id')
          .eq('is_active', true);
      if (events.any((event) => event['id'] != row?['id'])) {
        return 'Ya existe otro evento activo. Desactívalo antes de activar este.';
      }
    }

    if (widget.table == 'fraternities') {
      final fraternities = await client
          .from('fraternities')
          .select('id')
          .eq('event_id', payload['event_id'])
          .eq('number', payload['number']);
      if (fraternities.any((fraternity) => fraternity['id'] != row?['id'])) {
        return 'Ese número ya está asignado a otra fraternidad del evento.';
      }
    }

    return null;
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final formKey = GlobalKey<FormState>();
    final controllers = <String, TextEditingController>{};
    final values = <String, Object?>{};
    final selectedFiles = <String, PlatformFile>{};
    String? trackerEmail;

    if (widget.table == 'trackers' && row != null) {
      try {
        final result = await Supabase.instance.client.rpc(
          'admin_get_tracker_email',
          params: {'target_tracker_id': row['id']},
        );
        if (result != null && result is! String) {
          throw const FormatException(
            'La respuesta del correo del rastreador no es válida.',
          );
        }
        trackerEmail = result as String?;
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No se pudo cargar el correo del rastreador: $error',
              ),
            ),
          );
        }
        return;
      }
    }

    if (!mounted) return;

    for (final field in widget.fields) {
      final current = field.kind == _FieldKind.authEmail
          ? trackerEmail
          : row?[field.name] ?? field.defaultValue;
      if (field.kind == _FieldKind.imageFile) {
        values[field.name] = current;
      } else if (field.kind == _FieldKind.boolean ||
          field.kind == _FieldKind.choice) {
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
              autovalidateMode: AutovalidateMode.onUserInteraction,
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
                        _choiceField(field, values, setDialogState, row)
                      else if (field.kind == _FieldKind.imageFile)
                        _imageFileField(
                          field,
                          values,
                          selectedFiles,
                          setDialogState,
                        )
                      else
                        TextFormField(
                          controller: controllers[field.name],
                          keyboardType: field.name == 'phone'
                              ? TextInputType.number
                              : field.name == 'number'
                              ? const TextInputType.numberWithOptions(
                                  decimal: false,
                                )
                              : field.kind == _FieldKind.authEmail
                              ? TextInputType.emailAddress
                              : field.kind == _FieldKind.number
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                  signed: true,
                                )
                              : field.kind == _FieldKind.date
                              ? TextInputType.datetime
                              : TextInputType.text,
                          inputFormatters: _inputFormatters(field),
                          maxLines: field.kind == _FieldKind.multiline ? 3 : 1,
                          decoration: InputDecoration(
                            labelText: field.label,
                            helperText: switch (field.kind) {
                              _FieldKind.date => 'Formato: AAAA-MM-DD',
                              _FieldKind.authEmail when row != null =>
                                'Correo de la cuenta vinculada en Supabase Auth.',
                              _FieldKind.authEmail =>
                                'Primero crea la cuenta en Supabase Authentication.',
                              _ => null,
                            },
                          ),
                          validator: (value) {
                            if (field.required &&
                                (value == null || value.trim().isEmpty)) {
                              return 'Este campo es obligatorio.';
                            }
                            if (field.kind == _FieldKind.authEmail &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                !RegExp(
                                  r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                ).hasMatch(value.trim())) {
                              return 'Ingresa un correo electrónico válido.';
                            }
                            if (field.kind == _FieldKind.number &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                num.tryParse(value.trim()) == null) {
                              return 'Ingresa un número válido.';
                            }
                            if (field.name == 'number' &&
                                value != null &&
                                value.trim().isNotEmpty) {
                              final number = num.tryParse(value.trim());
                              if (number != null &&
                                  (number <= 0 || number % 1 != 0)) {
                                return 'Ingresa un número entero mayor que cero.';
                              }
                            }
                            if (field.name == 'phone' &&
                                value != null &&
                                value.trim().isNotEmpty) {
                              final phone = value.trim();
                              if (!RegExp(r'^\d{7,15}$').hasMatch(phone)) {
                                return 'El teléfono debe tener solo números y entre 7 y 15 dígitos.';
                              }
                            }
                            final nameMustNotContainDigits =
                                _requiresLettersOnly(field);
                            if (nameMustNotContainDigits &&
                                value != null &&
                                RegExp(r'\d').hasMatch(value)) {
                              return switch (field.name) {
                                'full_name' =>
                                  'El nombre completo no puede contener números.',
                                'dance_style' =>
                                  'El nombre de la danza no puede contener números.',
                                'city' =>
                                  'La ciudad no puede contener números.',
                                'name' when widget.table == 'events' =>
                                  'El nombre del evento no puede contener números.',
                                _ =>
                                  'El nombre de la fraternidad no puede contener números.',
                              };
                            }
                            if (nameMustNotContainDigits &&
                                value != null &&
                                value.trim().isNotEmpty &&
                                !RegExp(
                                  r"^[\p{L}\p{M}]+(?:[ '\u2019.-][\p{L}\p{M}]+)*$",
                                  unicode: true,
                                ).hasMatch(value.trim())) {
                              return 'Usa letras, espacios, apóstrofes o guiones.';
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
                                value.trim().isNotEmpty) {
                              final dateText = value.trim();
                              final date = DateTime.tryParse(dateText);
                              if (!RegExp(
                                    r'^\d{4}-\d{2}-\d{2}$',
                                  ).hasMatch(dateText) ||
                                  date == null ||
                                  date.toIso8601String().substring(0, 10) !=
                                      dateText) {
                                return 'Usa una fecha válida AAAA-MM-DD.';
                              }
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
        if (field.kind == _FieldKind.authEmail ||
            field.kind == _FieldKind.imageFile) {
          continue;
        } else if (field.kind == _FieldKind.boolean) {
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

      final client = Supabase.instance.client;
      String? uploadedLogoPath;
      try {
        final businessRuleError = await _validateBusinessRules(
          client,
          payload,
          row,
        );
        if (businessRuleError != null) {
          throw StateError(businessRuleError);
        }

        final logoField = widget.fields
            .where((field) => field.kind == _FieldKind.imageFile)
            .firstOrNull;
        final logoFile = logoField == null
            ? null
            : selectedFiles[logoField.name];
        if (logoField != null && logoFile != null) {
          final upload = await _uploadLogo(logoFile);
          uploadedLogoPath = upload.$1;
          payload[logoField.name] = upload.$2;
        }

        if (widget.table == 'trackers') {
          final emailField = widget.fields.firstWhere(
            (field) => field.kind == _FieldKind.authEmail,
          );
          final email = controllers[emailField.name]!.text.trim();
          await client.rpc(
            'admin_save_tracker',
            params: {
              'target_tracker_id': row?['id'],
              'target_email': email.isEmpty ? null : email,
              'target_fraternity_id': payload['fraternity_id'],
              'target_full_name': payload['full_name'],
              'target_phone': payload['phone'],
              'target_is_active': payload['is_active'],
            },
          );
        } else {
          final query = client.from(widget.table);
          if (row == null) {
            await query.insert(payload);
          } else {
            await query.update(payload).eq('id', row['id']);
          }
        }
        await _load();
      } on Object catch (error) {
        var message = 'No se pudo guardar: $error';
        if (uploadedLogoPath != null) {
          try {
            await client.storage.from('fraternity-logos').remove([
              uploadedLogoPath,
            ]);
          } on Object catch (cleanupError) {
            message += '\nNo se pudo eliminar el archivo subido: $cleanupError';
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(message)));
        }
      }
    }

    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  Future<(String, String)> _uploadLogo(PlatformFile file) async {
    final bytes = file.bytes;
    if (bytes == null) {
      throw const FormatException('No se pudieron leer los datos del logo.');
    }
    if (file.size > 10 * 1024 * 1024) {
      throw const FormatException('El logo no puede superar los 10 MB.');
    }

    final extension = file.name.split('.').last.toLowerCase();
    final contentType = switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => throw const FormatException('El logo debe ser PNG, JPG o WEBP.'),
    };
    final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path =
        'fraternities/${DateTime.now().toUtc().microsecondsSinceEpoch}_$safeName';
    final storage = Supabase.instance.client.storage.from('fraternity-logos');
    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType),
    );
    return (path, storage.getPublicUrl(path));
  }

  Widget _imageFileField(
    _AdminField field,
    Map<String, Object?> values,
    Map<String, PlatformFile> selectedFiles,
    StateSetter setDialogState,
  ) {
    final selectedFile = selectedFiles[field.name];
    final existingUrl = values[field.name]?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedFile?.bytes != null)
          Image.memory(
            selectedFile!.bytes!,
            width: 96,
            height: 96,
            fit: BoxFit.cover,
          )
        else if (existingUrl != null && existingUrl.isNotEmpty)
          Image.network(
            existingUrl,
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () async {
              try {
                final result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
                  withData: true,
                );
                if (result == null || result.files.isEmpty) return;
                final file = result.files.single;
                if (file.bytes == null) {
                  throw const FormatException(
                    'No se pudo leer el archivo seleccionado.',
                  );
                }
                if (file.size > 10 * 1024 * 1024) {
                  throw const FormatException(
                    'El logo no puede superar los 10 MB.',
                  );
                }
                if (!mounted) return;
                setDialogState(() {
                  selectedFiles[field.name] = file;
                  values[field.name] = file.name;
                });
              } on Object catch (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('No se pudo seleccionar el logo: $error'),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.upload_file),
            label: Text(
              selectedFile?.name ??
                  (existingUrl == null || existingUrl.isEmpty
                      ? 'Subir archivo de imagen'
                      : 'Cambiar logo'),
            ),
          ),
        ),
      ],
    );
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

  Future<void> _unlinkTracker(Map<String, dynamic> row) async {
    final trackerName = row['full_name']?.toString().trim().isNotEmpty == true
        ? row['full_name'].toString()
        : 'Este rastreador';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desvincular rastreador'),
        content: Text(
          '$trackerName se quitará de la fraternidad y quedará desactivado. '
          'La cuenta y sus datos se conservarán, pero se eliminará su última '
          'ubicación del mapa.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desvincular'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await Supabase.instance.client.rpc(
        'admin_unlink_tracker',
        params: {'target_tracker_id': row['id']},
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rastreador desvinculado y desactivado.'),
          ),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo desvincular el rastreador: $error'),
          ),
        );
      }
    }
  }

  Widget _choiceField(
    _AdminField field,
    Map<String, Object?> values,
    StateSetter setDialogState,
    Map<String, dynamic>? editingRow,
  ) {
    final options = field.choices.isNotEmpty
        ? field.choices.entries
              .map((entry) => {'value': entry.key, 'label': entry.value})
              .toList()
        : _choices[field.name] ?? [];
    if (widget.table == 'trackers' && field.name == 'fraternity_id') {
      final occupiedFraternityIds = _rows
          .where(
            (tracker) =>
                tracker['fraternity_id'] != null &&
                tracker['id'] != editingRow?['id'],
          )
          .map((tracker) => tracker['fraternity_id']?.toString())
          .whereType<String>()
          .toSet();
      options.removeWhere(
        (option) => occupiedFraternityIds.contains(option['value']),
      );
    }

    final selected = values[field.name]?.toString();
    return DropdownButtonFormField<String>(
      value: options.any((option) => option['value'] == selected)
          ? selected
          : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: field.label),
      items: [
        for (final option in options)
          DropdownMenuItem(
            value: option['value'],
            child: Text(
              option['label'] ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      validator: field.required
          ? (value) {
              if (options.isEmpty) {
                if (widget.table == 'trackers' &&
                    field.name == 'fraternity_id') {
                  return 'Todas las fraternidades ya tienen un rastreador asignado.';
                }
                return 'No hay opciones disponibles para ${field.label.toLowerCase()}.';
              }
              return value == null ? 'Selecciona una opción.' : null;
            }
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

    final compact = MediaQuery.sizeOf(context).width < 620;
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
                                color: active
                                    ? AppColors.staffAccent
                                    : Theme.of(context).colorScheme.outline,
                              )
                            : null,
                        trailing: compact
                            ? PopupMenuButton<String>(
                                tooltip: 'Acciones',
                                onSelected: (action) {
                                  if (action == 'unlink') {
                                    _unlinkTracker(row);
                                  } else if (action == 'edit') {
                                    _edit(row);
                                  } else if (action == 'delete') {
                                    _delete(row);
                                  }
                                },
                                itemBuilder: (context) => [
                                  if (widget.table == 'trackers' &&
                                      row['fraternity_id'] != null)
                                    const PopupMenuItem(
                                      value: 'unlink',
                                      child: Row(
                                        children: [
                                          Icon(Icons.link_off),
                                          SizedBox(width: 12),
                                          Text('Desvincular'),
                                        ],
                                      ),
                                    ),
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit_outlined),
                                        SizedBox(width: 12),
                                        Text('Editar'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline),
                                        SizedBox(width: 12),
                                        Text('Eliminar'),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Wrap(
                                spacing: 4,
                                children: [
                                  if (widget.table == 'trackers' &&
                                      row['fraternity_id'] != null)
                                    IconButton(
                                      tooltip: 'Desvincular de la fraternidad',
                                      onPressed: () => _unlinkTracker(row),
                                      icon: const Icon(Icons.link_off),
                                    ),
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
