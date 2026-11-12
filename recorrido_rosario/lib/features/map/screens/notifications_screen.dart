import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final StreamController<_PublicNotices> _noticeController;
  late final Stream<_PublicNotices> _notices;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _noticeController = StreamController<_PublicNotices>();
    _notices = _noticeController.stream;
    _refreshNotices();
    final client = Supabase.instance.client;
    _channel = client
        .channel('public-notifications')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'app_notifications',
          callback: (_) => _refreshNotices(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'app_update_notice',
          callback: (_) => _refreshNotices(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) {
      unawaited(Supabase.instance.client.removeChannel(channel));
    }
    unawaited(_noticeController.close());
    super.dispose();
  }

  Future<void> _refreshNotices() async {
    try {
      final notices = await _loadNotices();
      if (!_noticeController.isClosed) _noticeController.add(notices);
    } on Object catch (error, stackTrace) {
      if (!_noticeController.isClosed) {
        _noticeController.addError(error, stackTrace);
      }
    }
  }

  Future<_PublicNotices> _loadNotices() async {
    final client = Supabase.instance.client;
    final updateNotice = await client
        .from('app_update_notice')
        .select('message,is_active')
        .maybeSingle();
    final notifications = await client
        .from('app_notifications')
        .select('title,body,created_at')
        .order('created_at', ascending: false)
        .limit(50);
    return _PublicNotices(
      updateMessage: updateNotice != null && updateNotice['is_active'] == true
          ? updateNotice['message'] as String?
          : null,
      notifications: notifications.cast<Map<String, dynamic>>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      appBar: AppBar(
        title: const Text('Notificaciones'),
        backgroundColor: const Color(0xFF1E2538),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<_PublicNotices>(
        stream: _notices,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudieron cargar los avisos: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final notices = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              await _refreshNotices();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (notices.updateMessage != null &&
                    notices.updateMessage!.isNotEmpty)
                  Card(
                    color: const Color(0xFF1E2538),
                    child: ListTile(
                      leading: const Icon(
                        Icons.system_update_alt,
                        color: Color(0xFF34D399),
                      ),
                      title: const Text(
                        'Aviso de actualización',
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        notices.updateMessage!,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                if (notices.notifications.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 32),
                    child: Text(
                      'Todavía no hay avisos del recorrido.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                else
                  for (final notice in notices.notifications)
                    Card(
                      color: const Color(0xFF1E2538),
                      child: ListTile(
                        leading: const Icon(
                          Icons.notifications_active_outlined,
                          color: Color(0xFF34D399),
                        ),
                        title: Text(
                          notice['title'].toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${notice['body']}\n${_formatDate(notice['created_at'])}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        isThreeLine: true,
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _PublicNotices {
  const _PublicNotices({
    required this.updateMessage,
    required this.notifications,
  });

  final String? updateMessage;
  final List<Map<String, dynamic>> notifications;
}
