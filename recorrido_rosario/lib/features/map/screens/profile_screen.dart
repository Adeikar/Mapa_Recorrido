import 'package:flutter/material.dart';
import '../../auth/tracker_login_screen.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111622),
      body: ListView(
        children: [
          ListTile(leading: const Icon(Icons.badge_outlined, color: Colors.white),
          title: const Text('Acceso para el personal de control', style: TextStyle(color: Colors.white),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.white),
          onTap: (){
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (context) => const TrackerLoginScreen(),
              ),
            );
           },
          ),
        ],
      )
    );
  }
}