import 'package:flutter/material.dart';
import '../../auth/tracker_login_screen.dart';

import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  StreamSubscription<AuthState>? _authSubscription;
  bool _hasSession = false;

  @override
  void initState() {
    super.initState();

    final auth = Supabase.instance.client.auth;

    // Lee la sesión de supabase
    _hasSession = auth.currentSession != null;

    // Mantiene Perfil
    _authSubscription = auth.onAuthStateChange.listen((authState) {
      if (!mounted) return;

      setState(() {
        _hasSession = authState.session != null;
      });
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata;
    final name = metadata == null 
        ? null 
        : metadata['full_name'] ?? metadata['name'];

    final activeUser = name is String && name.trim().isNotEmpty
        ? name.trim()
        : user?.email;
    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.badge_outlined, color: Colors.white),
            subtitle: Text(
              _hasSession
                  ? 'Sesion activa de: ${activeUser ?? 'usuario'}'
                  : 'No hay una sesion activa',
              style: const TextStyle(color: Colors.white70),
            ),
            title: Text(
              _hasSession
                  ? 'Volver al módulo de personal'
                  : 'Acceso para el personal de control',
              style: const TextStyle(color: Colors.white),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.white),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const TrackerLoginScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
