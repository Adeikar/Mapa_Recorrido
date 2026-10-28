import 'package:flutter/material.dart';
import 'package:recorrido_rosario/features/map/screens/fraternities_screen.dart';
import 'package:recorrido_rosario/features/map/screens/notifications_screen.dart';
import 'package:recorrido_rosario/features/map/screens/map_screen.dart';
import 'package:recorrido_rosario/features/map/screens/services_screen.dart';
import 'package:recorrido_rosario/features/map/screens/profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  //Lsita de pantalla
  final List<Widget> _screens = [
    const MapScreen(),
    const FraternitiesScreen(),
    const ServicesScreen(),
    const NotificationsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type:
            BottomNavigationBarType.fixed, // Necesario para más de 3 elementos
        backgroundColor: const Color(0xFF1E2538),
        selectedItemColor: const Color(0xFF34D399),
        unselectedItemColor: Colors.white70,
        elevation: 12,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Mapa'),
          BottomNavigationBarItem(
            icon: Icon(Icons.group),
            label: 'Fraternidades',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build_circle),
            label: 'Servicios',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications),
            label: 'Avisos',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }
}
