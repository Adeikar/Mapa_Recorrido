import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import 'morenada_mascot.dart';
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
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isResumingSession = false;
  bool _isPasswordVisible = false;
  bool _isEmailFocused = false;
  bool _isPasswordFocused = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener(_updateFieldFocus);
    _passwordFocusNode.addListener(_updateFieldFocus);

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return;

    _isLoading = true;
    _isResumingSession = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _signIn(resumedSession: session);
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode
      ..removeListener(_updateFieldFocus)
      ..dispose();
    _passwordFocusNode
      ..removeListener(_updateFieldFocus)
      ..dispose();
    super.dispose();
  }

  void _updateFieldFocus() {
    if (!mounted) return;
    setState(() {
      _isEmailFocused = _emailFocusNode.hasFocus;
      _isPasswordFocused = _passwordFocusNode.hasFocus;
    });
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

      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        await client.auth.signOut();
        if (mounted) {
          setState(() {
            _errorMessage =
                'El rastreo solo se puede usar desde la aplicación Android.';
          });
        }
        return;
      }

      final tracker = await client
          .from('trackers')
          .select('fraternity_id, is_active')
          .eq('user_id', user.id)
          .maybeSingle()
          .timeout(_requestTimeout);

      final fraternityId = tracker?['fraternity_id'];
      if (tracker == null ||
          tracker['is_active'] != true ||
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.publicCanvasDark,
      body: _isResumingSession
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Verificando la sesión guardada...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            )
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final mascotSize = constraints.maxWidth < 380 ? 190.0 : 230.0;
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight > 48
                            ? constraints.maxHeight - 48
                            : 0,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: mascotSize,
                                child: MorenadaMascot(
                                  lookAtEmail: _isEmailFocused,
                                  coverEyes: _isPasswordFocused,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Acceso del personal',
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                textAlign: TextAlign.center,
                              ),
                              if (kIsWeb ||
                                  defaultTargetPlatform !=
                                      TargetPlatform.android) ...[
                                const SizedBox(height: 10),
                                const Text(
                                  'Los rastreadores deben usar la aplicación Android. '
                                  'En la web solo pueden ingresar los administradores.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFFD8EBDD),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              Card(
                                color: const Color(0xFFF8FAFC),
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      TextFormField(
                                        controller: _emailController,
                                        focusNode: _emailFocusNode,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        style: const TextStyle(
                                          color: Color(0xFF172033),
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Correo electrónico',
                                          labelStyle: TextStyle(
                                            color: Color(0xFF64748B),
                                          ),
                                          prefixIcon: Icon(
                                            Icons.email_outlined,
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      TextFormField(
                                        controller: _passwordController,
                                        focusNode: _passwordFocusNode,
                                        obscureText: !_isPasswordVisible,
                                        style: const TextStyle(
                                          color: Color(0xFF172033),
                                        ),
                                        decoration: InputDecoration(
                                          labelText: 'Contraseña',
                                          labelStyle: const TextStyle(
                                            color: Color(0xFF64748B),
                                          ),
                                          prefixIcon: const Icon(
                                            Icons.lock_outline,
                                          ),
                                          suffixIcon: IconButton(
                                            tooltip: _isPasswordVisible
                                                ? 'Ocultar contraseña'
                                                : 'Mostrar contraseña',
                                            onPressed: () => setState(
                                              () => _isPasswordVisible =
                                                  !_isPasswordVisible,
                                            ),
                                            icon: Icon(
                                              _isPasswordVisible
                                                  ? Icons.visibility_off
                                                  : Icons.visibility,
                                            ),
                                          ),
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: const OutlineInputBorder(),
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      if (_errorMessage != null) ...[
                                        Text(
                                          _errorMessage!,
                                          style: const TextStyle(
                                            color: Color(0xFFB91C1C),
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF34D399,
                                          ),
                                          foregroundColor: AppColors.primary,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 15,
                                          ),
                                        ),
                                        onPressed: _isLoading ? null : _signIn,
                                        child: _isLoading
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Text('Iniciar sesión'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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
