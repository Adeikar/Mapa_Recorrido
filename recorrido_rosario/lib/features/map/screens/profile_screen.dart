import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      appBar: AppBar(
        title: const Text('Perfil'),
        backgroundColor: const Color(0xFF1E2538),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
    );
  }
}