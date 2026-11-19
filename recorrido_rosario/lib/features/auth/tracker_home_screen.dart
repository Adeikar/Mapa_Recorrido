import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class TrackerHomeScreen extends StatefulWidget {
  const TrackerHomeScreen({
    super.key,
    required this.fraternityName,
    required this.fraternityNumber,
    required this.status,
  });

  final String fraternityName;
  final int fraternityNumber;
  final String status;

  @override
  State<TrackerHomeScreen> createState() => _TrackerHomeScreenState();
}

class _TrackerHomeScreenState extends State<TrackerHomeScreen> {
  late String _status = widget.status;
  bool _isUpdatingStatus = false;
  bool _isTracking = false;
  bool _isSendingLocation = false;
  StreamSubscription<Position>? _positionSubscription;
  DateTime? _lastLocationUpdate;
  String? _errorMessage;

  @override
  void dispose() {
    final subscription = _positionSubscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }

  String get statusLabel {
    return switch (_status) {
      'pending' => 'Pendiente de inicio',
      'started' => 'En recorrido',
      'halfway' => 'Por llegar al palco',
      'finished' => 'Recorrido terminado',
      _ => _status,
    };
  }

  String? get nextStatus {
    return switch (_status) {
      'pending' => 'started',
      'started' => 'halfway',
      'halfway' => 'finished',
      _ => null,
    };
  }

  String? get nextStatusLabel {
    return switch (nextStatus) {
      'started' => 'Iniciar recorrido',
      'halfway' => 'Por llegar al palco',
      'finished' => 'Finalizar recorrido',
      _ => null,
    };
  }

  Future<void> _updateStatus() async {
    final targetStatus = nextStatus;
    if (targetStatus == null) return;

    setState(() {
      _isUpdatingStatus = true;
      _errorMessage = null;
    });

    try {
      await Supabase.instance.client.rpc(
        'tracker_update_fraternity_status',
        params: {'target_status': targetStatus},
      );
      if (mounted) {
        setState(() => _status = targetStatus);
        if (targetStatus == 'finished') {
          _stopTracking();
        }
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'No se pudo actualizar: $error');
      }
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Future<void> _startTracking() async {
    setState(() {
      _isUpdatingStatus = true;
      _errorMessage = null;
    });

    try {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        throw StateError(
          'El rastreo solo está disponible en la aplicación Android.',
        );
      }

      if (!await Permission.notification.request().isGranted) {
        throw StateError(
          'Activa las notificaciones para ver el aviso persistente del rastreo.',
        );
      }

      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Activa los servicios de ubicación del dispositivo.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Se necesita permiso de ubicación para rastrear.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw StateError(
          'El permiso está bloqueado. Habilítalo desde la configuración del dispositivo.',
        );
      }

      if (permission == LocationPermission.whileInUse) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.always) {
        throw StateError(
          'Para compartir con la pantalla apagada, configura Ubicación como "Permitir todo el tiempo" en los ajustes de la aplicación.',
        );
      }

      final locationSent = await _sendCurrentLocation();
      if (!locationSent) return;
      if (!mounted) return;
      final subscription =
          Geolocator.getPositionStream(
            locationSettings: AndroidSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 0,
              intervalDuration: const Duration(seconds: 10),
              foregroundNotificationConfig: ForegroundNotificationConfig(
                notificationTitle: 'Ubicación compartida',
                notificationText:
                    'Se comparte la ubicación de ${widget.fraternityName}.',
                notificationChannelName: 'Seguimiento de fraternidades',
                enableWakeLock: true,
                setOngoing: true,
              ),
            ),
          ).listen(
            (position) => unawaited(_publishPosition(position)),
            onError: (Object error) {
              _stopTracking(
                message: 'Se detuvo el servicio de ubicación: $error',
              );
            },
          );
      _positionSubscription = subscription;
      setState(() => _isTracking = true);
    } on Object catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Future<bool> _sendCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      return await _publishPosition(position);
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = 'No se pudo enviar la ubicación: $error',
        );
      }
      return false;
    }
  }

  Future<bool> _publishPosition(Position position) async {
    if (_isSendingLocation) return false;
    _isSendingLocation = true;
    try {
      await Supabase.instance.client.rpc(
        'tracker_publish_location',
        params: {
          'target_latitude': position.latitude,
          'target_longitude': position.longitude,
        },
      );
      if (mounted) {
        setState(() {
          _lastLocationUpdate = DateTime.now();
          _errorMessage = null;
        });
      }
      return true;
    } on Object catch (error) {
      if (mounted) {
        setState(
          () => _errorMessage = 'No se pudo enviar la ubicación: $error',
        );
      }
      return false;
    } finally {
      _isSendingLocation = false;
    }
  }

  void _stopTracking({String? message}) {
    final subscription = _positionSubscription;
    _positionSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    if (mounted) {
      setState(() {
        _isTracking = false;
        if (message != null) _errorMessage = message;
      });
    }
  }

  Future<void> _signOut(BuildContext context) async {
    _stopTracking();
    await Supabase.instance.client.auth.signOut();

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.staffTheme(Theme.of(context)),
      child: Builder(builder: _buildTrackerScreen),
    );
  }

  Widget _buildTrackerScreen(BuildContext context) {
    final statusColor = switch (_status) {
      'started' => const Color(0xFF059669),
      'halfway' => const Color(0xFFD97706),
      'finished' => const Color(0xFF2563EB),
      _ => Theme.of(context).colorScheme.outline,
    };

    final actions = <Widget>[];
    if (nextStatusLabel != null) {
      actions.add(
        FilledButton(
          onPressed: _isUpdatingStatus ? null : _updateStatus,
          child: _isUpdatingStatus
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(nextStatusLabel!),
        ),
      );
    }
    if ((_status == 'started' || _status == 'halfway') && !_isTracking) {
      actions.add(
        FilledButton.icon(
          onPressed: _isUpdatingStatus ? null : _startTracking,
          icon: const Icon(Icons.my_location),
          label: Text(
            _isUpdatingStatus
                ? 'Conectando ubicación…'
                : 'Compartir mi ubicación',
          ),
        ),
      );
    }
    if (_isTracking) {
      actions.add(
        OutlinedButton(
          onPressed: () =>
              _stopTracking(message: 'Dejaste de compartir tu ubicación.'),
          child: const Text('Pausar ubicación'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Módulo de rastreo'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 560;
            return SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 16 : 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(compact ? 20 : 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.staffAccent.withValues(
                                  alpha: 0.18,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.groups,
                                size: 32,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Fraternidad ${widget.fraternityNumber}',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  letterSpacing: 0.6,
                                ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.fraternityName,
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.route_outlined, color: statusColor),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Estado del recorrido',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        statusLabel,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              color: statusColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isTracking) ...[
                            const SizedBox(height: 12),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              leading: const Icon(
                                Icons.my_location,
                                color: AppColors.staffAccent,
                              ),
                              title: const Text('Ubicación compartida'),
                              subtitle: Text(
                                _lastLocationUpdate == null
                                    ? 'Actualizando cada 10 segundos'
                                    : 'Última actualización: '
                                          '${_lastLocationUpdate!.hour.toString().padLeft(2, '0')}:'
                                          '${_lastLocationUpdate!.minute.toString().padLeft(2, '0')}:'
                                          '${_lastLocationUpdate!.second.toString().padLeft(2, '0')}',
                              ),
                            ),
                          ],
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          if ((_status == 'started' || _status == 'halfway') &&
                              !_isTracking) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Al compartir, el rastreo seguirá con la pantalla apagada. '
                              'Android mostrará una notificación mientras esté activo.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          if (actions.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            if (compact)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (
                                    var index = 0;
                                    index < actions.length;
                                    index++
                                  ) ...[
                                    if (index > 0) const SizedBox(height: 10),
                                    actions[index],
                                  ],
                                ],
                              )
                            else
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 12,
                                runSpacing: 12,
                                children: actions,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
