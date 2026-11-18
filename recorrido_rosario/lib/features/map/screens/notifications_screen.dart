import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../fraternities/providers/fraternities_provider.dart';
import '../providers/public_preferences_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  late final StreamController<_PublicNotices> _noticeController;
  late final Stream<_PublicNotices> _notices;
  RealtimeChannel? _channel;
  String _selectedFilter = 'all';
  final Set<String> _readNoticeIds = {};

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark
        ? AppColors.publicTextDark
        : AppColors.publicTextLight;
    final muted = isDark
        ? AppColors.publicMutedDark
        : AppColors.publicMutedLight;
    final surface = isDark
        ? AppColors.publicSurfaceDark
        : AppColors.publicSurfaceLight;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.publicBorderLight;
    final notificationsEnabled = ref.watch(publicNotificationsEnabledProvider);
    final followedIds = ref.watch(followedFraternitiesProvider);
    final followedNames = (ref.watch(fraternitiesProvider).valueOrNull ?? [])
        .where((fraternity) => followedIds.contains(fraternity.id))
        .map((fraternity) => fraternity.name.toLowerCase())
        .toList(growable: false);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.publicCanvasDark
          : AppColors.publicCanvasLight,
      appBar: AppBar(
        titleSpacing: 20,
        backgroundColor: surface,
        foregroundColor: foreground,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notificaciones',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              'Lo que pasa en tu recorrido',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Marcar todas como leídas',
            onPressed: _markAllAsRead,
            icon: const Icon(Icons.done_all_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: StreamBuilder<_PublicNotices>(
          stream: _notices,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudieron cargar los avisos: ${snapshot.error}',
                    style: TextStyle(color: foreground),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final notices = snapshot.data!;
            final filteredNotifications = notices.notifications
                .where(
                  (notice) =>
                      _matchesFilter(notice, followedNames: followedNames),
                )
                .toList(growable: false);

            return RefreshIndicator(
              onRefresh: _refreshNotices,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _statusBanner(isDark),
                          const SizedBox(height: 14),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _FilterChip(
                                  label: 'Todas',
                                  count: notices.notifications.length,
                                  selected: _selectedFilter == 'all',
                                  onTap: () =>
                                      setState(() => _selectedFilter = 'all'),
                                ),
                                const SizedBox(width: 8),
                                _FilterChip(
                                  label: 'Siguiendo',
                                  selected: _selectedFilter == 'following',
                                  onTap: () => setState(
                                    () => _selectedFilter = 'following',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _FilterChip(
                                  label: 'Servicios',
                                  selected: _selectedFilter == 'services',
                                  onTap: () => setState(
                                    () => _selectedFilter = 'services',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Text(
                                'Avisos recientes',
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: _markAllAsRead,
                                child: const Text('Marcar todas como leídas'),
                              ),
                            ],
                          ),
                          if (!notificationsEnabled) ...[
                            const SizedBox(height: 6),
                            _messageCard(
                              surface: surface,
                              border: border,
                              foreground: foreground,
                              muted: muted,
                              icon: Icons.notifications_off_outlined,
                              title: 'Avisos pausados',
                              message:
                                  'Puedes volver a activarlos desde tu perfil.',
                            ),
                          ] else ...[
                            if (notices.updateMessage?.isNotEmpty == true)
                              _noticeCard(
                                context: context,
                                surface: surface,
                                border: border,
                                foreground: foreground,
                                muted: muted,
                                title: 'Aviso de actualización',
                                body: notices.updateMessage!,
                                date: null,
                                id: 'app-update-${notices.updateMessage}',
                                kind: _NoticeKind.app,
                              ),
                            if (filteredNotifications.isEmpty)
                              _messageCard(
                                surface: surface,
                                border: border,
                                foreground: foreground,
                                muted: muted,
                                icon: Icons.notifications_none_rounded,
                                title: _selectedFilter == 'following'
                                    ? 'Aún no hay avisos de tus favoritas'
                                    : _selectedFilter == 'services'
                                    ? 'No hay avisos de servicios'
                                    : 'Todavía no hay avisos',
                                message:
                                    _selectedFilter == 'following' &&
                                        followedNames.isEmpty
                                    ? 'Sigue una fraternidad para encontrar '
                                          'sus novedades aquí.'
                                    : 'Cuando haya novedades del recorrido, '
                                          'aparecerán aquí.',
                              )
                            else
                              for (final notice in filteredNotifications)
                                _noticeCard(
                                  context: context,
                                  surface: surface,
                                  border: border,
                                  foreground: foreground,
                                  muted: muted,
                                  title:
                                      notice['title']?.toString() ??
                                      'Aviso del recorrido',
                                  body: notice['body']?.toString() ?? '',
                                  date: notice['created_at'],
                                  id: _noticeId(notice),
                                  kind: _noticeKind(notice),
                                ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            'Los avisos se muestran según la información '
                            'publicada para el recorrido.',
                            style: TextStyle(color: muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  bool _matchesFilter(
    Map<String, dynamic> notice, {
    required List<String> followedNames,
  }) {
    final content = '${notice['title'] ?? ''} ${notice['body'] ?? ''}'
        .toLowerCase();
    return switch (_selectedFilter) {
      'services' => _noticeKind(notice) == _NoticeKind.service,
      'following' => followedNames.any(
        (name) => name.isNotEmpty && content.contains(name),
      ),
      _ => true,
    };
  }

  Widget _statusBanner(bool isDark) {
    return Container(
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E382B) : const Color(0xFFE7F3E9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'AVISOS DEL RECORRIDO · Información pública',
        style: TextStyle(
          color: isDark ? AppColors.publicAccent : AppColors.publicGreen,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.25,
        ),
      ),
    );
  }

  Widget _noticeCard({
    required BuildContext context,
    required Color surface,
    required Color border,
    required Color foreground,
    required Color muted,
    required String title,
    required String body,
    required Object? date,
    required String id,
    required _NoticeKind kind,
  }) {
    final unread =
        !_readNoticeIds.contains('*') && !_readNoticeIds.contains(id);
    final color = switch (kind) {
      _NoticeKind.service => const Color(0xFFEF6F5C),
      _NoticeKind.app => const Color(0xFF0F9B6C),
      _NoticeKind.fraternity => const Color(0xFF9575CD),
    };
    final icon = switch (kind) {
      _NoticeKind.service => Icons.medical_services_outlined,
      _NoticeKind.app => Icons.tips_and_updates_outlined,
      _NoticeKind.fraternity => Icons.route_outlined,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _readNoticeIds.add(id)),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _kindLabel(kind),
                            style: TextStyle(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.publicGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        body,
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Text(
                      _formatRelativeDate(date),
                      style: TextStyle(color: muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _messageCard({
    required Color surface,
    required Color border,
    required Color foreground,
    required Color muted,
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.publicGreen, size: 26),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: foreground,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  void _markAllAsRead() {
    if (!mounted) return;
    setState(() => _readNoticeIds.addAll({'*'}));
  }

  String _noticeId(Map<String, dynamic> notice) {
    return '${notice['created_at'] ?? ''}:${notice['title'] ?? ''}:'
        '${notice['body'] ?? ''}';
  }

  _NoticeKind _noticeKind(Map<String, dynamic> notice) {
    final content = '${notice['title'] ?? ''} ${notice['body'] ?? ''}'
        .toLowerCase();
    if ([
      'servicio',
      'auxilio',
      'baño',
      'baño',
      'médic',
      'salud',
      'policía',
      'farmacia',
      'transporte',
    ].any(content.contains)) {
      return _NoticeKind.service;
    }
    if ([
      'fraternidad',
      'recorrido',
      'palco',
      'rastreador',
    ].any(content.contains)) {
      return _NoticeKind.fraternity;
    }
    return _NoticeKind.app;
  }

  String _kindLabel(_NoticeKind kind) {
    return switch (kind) {
      _NoticeKind.service => 'Servicios · Aviso',
      _NoticeKind.fraternity => 'Seguimiento · Recorrido',
      _NoticeKind.app => 'Aplicación · Información',
    };
  }

  String _formatRelativeDate(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Fecha no disponible';
    final difference = DateTime.now().difference(date);
    if (difference.isNegative || difference.inMinutes < 1) return 'Ahora';
    if (difference.inMinutes < 60) return 'Hace ${difference.inMinutes} min';
    if (difference.inHours < 24) return 'Hace ${difference.inHours} h';
    if (difference.inDays == 1) return 'Ayer';
    return 'Hace ${difference.inDays} días';
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(count == null ? label : '$label · $count'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.publicGreen,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.publicSurfaceDark
          : AppColors.publicSurfaceLight,
      side: BorderSide(
        color: selected ? AppColors.publicGreen : AppColors.publicBorderLight,
      ),
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : (Theme.of(context).brightness == Brightness.dark
                  ? AppColors.publicTextDark
                  : AppColors.publicTextLight),
        fontSize: 11,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

enum _NoticeKind { service, fraternity, app }

class _PublicNotices {
  const _PublicNotices({
    required this.updateMessage,
    required this.notifications,
  });

  final String? updateMessage;
  final List<Map<String, dynamic>> notifications;
}
