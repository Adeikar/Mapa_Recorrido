import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TrackerHomeScreen extends StatefulWidget {
  const TrackerHomeScreen({
    super.key,
    required this.trackerId,
    required this.fraternityId,
    required this.fraternityName,
    required this.fraternityNumber,
    required this.status,
  });

  final String trackerId;
  final String fraternityId;
  final String fraternityName;
  final int fraternityNumber;
  final String status;

  @override
  State<TrackerHomeScreen> createState() => _TrackerHomeScreenState();
}

class _TrackerHomeScreenState extends State<TrackerHomeScreen>
    with WidgetsBindingObserver {
  late String _status = widget.status;
  bool _isUpdatingStatus = false;
  bool _isTracking = false;
  bool _isSendingLocation = false;
  Timer? _locationTimer;
  DateTime? _lastLocationUpdate;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _locationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _isTracking) {
      _stopTracking(
        message: 'El envío de ubicación se pausó al salir de esta pantalla.',
      );
    }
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

      final locationSent = await _sendCurrentLocation();
      if (!locationSent) return;
      if (!mounted) return;
      setState(() => _isTracking = true);
      _locationTimer?.cancel();
      _locationTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _sendCurrentLocation(),
      );
    } on Object catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isUpdatingStatus = false);
    }
  }

  Future<bool> _sendCurrentLocation() async {
    if (_isSendingLocation) return false;
    _isSendingLocation = true;
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
      await Supabase.instance.client.from('locations').upsert({
        'tracker_id': widget.trackerId,
        'fraternity_id': widget.fraternityId,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'tracker_id');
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
    _locationTimer?.cancel();
    _locationTimer = null;
    if (mounted) {
      setState(() {
        _isTracking = false;
        if (message != null) _errorMessage = message;
      });
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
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
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.groups, size: 64),
              const SizedBox(height: 16),
              Text(
                'Fraternidad ${widget.fraternityNumber}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                widget.fraternityName,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Text('Estado: $statusLabel'),
              if (_isTracking) ...[
                const SizedBox(height: 8),
                const Text('Compartiendo ubicación cada 10 segundos'),
                if (_lastLocationUpdate != null)
                  Text(
                    'Última actualización: '
                    '${_lastLocationUpdate!.hour.toString().padLeft(2, '0')}:'
                    '${_lastLocationUpdate!.minute.toString().padLeft(2, '0')}:'
                    '${_lastLocationUpdate!.second.toString().padLeft(2, '0')}',
                  ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 32),
              if (nextStatusLabel != null)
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
              if ((_status == 'started' || _status == 'halfway') &&
                  !_isTracking) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _isUpdatingStatus ? null : _startTracking,
                  icon: const Icon(Icons.my_location),
                  label: Text(
                    _isUpdatingStatus
                        ? 'Conectando ubicación…'
                        : 'Compartir mi ubicación',
                  ),
                ),
              ],
              if (_isTracking) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _stopTracking(
                    message: 'Dejaste de compartir tu ubicación.',
                  ),
                  child: const Text('Pausar ubicación'),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _signOut(context),
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
