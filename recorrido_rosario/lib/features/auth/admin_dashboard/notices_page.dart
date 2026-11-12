part of '../admin_dashboard_screen.dart';

class _NoticesPage extends StatefulWidget {
  const _NoticesPage();

  @override
  State<_NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<_NoticesPage> {
  final _messageController = TextEditingController();
  bool _isActive = false;
  bool _loading = true;
  bool _saving = false;
  Object? _error;
  List<Map<String, dynamic>> _notifications = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      final notice = await client
          .from('app_update_notice')
          .select('message,is_active')
          .maybeSingle();
      final notifications = await client
          .from('app_notifications')
          .select('id,title,body,created_at')
          .order('created_at', ascending: false)
          .limit(50);
      if (!mounted) return;
      setState(() {
        _messageController.text = notice?['message']?.toString() ?? '';
        _isActive = notice?['is_active'] == true;
        _notifications = notifications.cast<Map<String, dynamic>>();
        _loading = false;
      });
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _loading = false;
        });
      }
    }
  }

  Future<void> _saveNotice() async {
    setState(() => _saving = true);
    try {
      final client = Supabase.instance.client;
      await client.from('app_update_notice').upsert({
        'singleton': true,
        'message': _messageController.text.trim(),
        'is_active': _isActive,
        'updated_by': client.auth.currentUser?.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'singleton');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aviso de actualización guardado.')),
        );
      }
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _notifications.isEmpty) {
      return _ErrorPanel(
        message: 'No se pudieron cargar los avisos: $_error',
        onRetry: _load,
      );
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Aviso de actualización',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mostrar aviso al público'),
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
        ),
        TextField(
          controller: _messageController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Mensaje',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: _saving ? null : _saveNotice,
            child: Text(_saving ? 'Guardando…' : 'Guardar aviso'),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text('Error: $_error'),
        ],
        const SizedBox(height: 28),
        Text(
          'Avisos del recorrido',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (_notifications.isEmpty)
          const Text('Todavía no hay avisos.')
        else
          for (final notification in _notifications)
            Card(
              child: ListTile(
                title: Text(notification['title'].toString()),
                subtitle: Text(
                  '${notification['body']}\n'
                  '${_formatTimestamp(notification['created_at'])}',
                ),
                isThreeLine: true,
              ),
            ),
      ],
    );
  }
}
