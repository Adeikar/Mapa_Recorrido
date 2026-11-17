import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'tracker_home_screen.dart';
import 'admin_dashboard_screen.dart';

class TrackerLoginScreen extends StatefulWidget {
  const TrackerLoginScreen({super.key});

  @override
  State<TrackerLoginScreen> createState() => _TrackerLoginScreenState();
}

class _TrackerLoginScreenState extends State<TrackerLoginScreen> {
  static const _requestTimeout = Duration(seconds: 20);

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isResumingSession = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn({Session? resumedSession}) async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final client = Supabase.instance.client;
    final existingUser = resumedSession?.user ?? client.auth.currentUser;

    if (existingUser == null && (email.isEmpty || password.isEmpty)) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Escribe tu correo y contraseña para iniciar sesión.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user =
          existingUser ??
          (await client.auth
                  .signInWithPassword(email: email, password: password)
                  .timeout(_requestTimeout))
              .user;

      if (user == null) {
        await client.auth.signOut();
        if (mounted) {
          setState(() {
            _errorMessage = 'No se pudo verificar la cuenta.';
          });
        }
        return;
      }

      final admin = await client
          .from('app_admins')
          .select('user_id')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(_requestTimeout);
      if (admin != null) {
        if (!mounted) return;

        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (context) => const AdminDashboardScreen(),
          ),
        );
        return;
      }

      final tracker = await client
          .from('trackers')
          .select('id, fraternity_id, is_active')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(_requestTimeout);

      final trackerId = tracker?['id'];
      final fraternityId = tracker?['fraternity_id'];
      if (tracker == null ||
          tracker['is_active'] != true ||
          trackerId is! String ||
          fraternityId is! String ||
          fraternityId.isEmpty) {
        await client.auth.signOut();
        if (mounted) {
          setState(() {
            _errorMessage = 'Esta cuenta no tiene acceso activo de rastreador.';
          });
        }
        return;
      }

      final fraternity = await client
          .from('fraternities')
          .select('name, number, status')
          .eq('id', fraternityId)
          .maybeSingle()
          .timeout(_requestTimeout);

      if (fraternity == null) {
        await client.auth.signOut();
        if (mounted) {
          setState(() {
            _errorMessage = 'No se encontró la fraternidad asignada.';
          });
        }
        return;
      }

      final name = fraternity['name'];
      final number = fraternity['number'];
      final status = fraternity['status'];
      if (name is! String || number is! num || status is! String) {
        await client.auth.signOut();
        if (mounted) {
          setState(() {
            _errorMessage = 'Los datos de la fraternidad no son válidos.';
          });
        }
        return;
      }

      if (!mounted) return;

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) => TrackerHomeScreen(
            trackerId: trackerId,
            fraternityId: fraternityId,
            fraternityName: name,
            fraternityNumber: number.toInt(),
            status: status,
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'La verificación tardó demasiado. Revisa tu conexión e inténtalo otra vez.';
      });
    } on PostgrestException catch (error) {
      await client.auth.signOut();
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No se pudo verificar la asignación: ${error.message}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isResumingSession = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return;

    _isLoading = true;
    _isResumingSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _signIn(resumedSession: session);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFF1E2538)),
      backgroundColor: const Color(0xFF1E2538),
      body: _isResumingSession
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Verificando la sesión guardada...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_errorMessage != null) ...[
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: _isLoading ? null : _signIn,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Iniciar sesión'),
                  ),
                ],
              ),
            ),
    );
  }
}
