import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:recorrido_rosario/features/map/screens/fraternities_screen.dart';
import 'package:recorrido_rosario/features/map/screens/notifications_screen.dart';
import 'package:recorrido_rosario/features/map/screens/map_screen.dart';
import 'package:recorrido_rosario/features/map/screens/services_screen.dart';
import 'package:recorrido_rosario/features/map/screens/profile_screen.dart';
import 'package:recorrido_rosario/data/models/fraternity_model.dart';
import 'package:recorrido_rosario/features/map/providers/map_route_provider.dart';
import 'package:recorrido_rosario/core/theme/app_theme.dart';
import 'web_public_dashboard.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  FraternityModel? _selectedFraternity;
  MapServiceLocation? _selectedService;
  final List<Widget?> _pages = List<Widget?>.filled(5, null);

  @override
  Widget build(BuildContext context) {
    if (kIsWeb && MediaQuery.sizeOf(context).width >= 1000) {
      return WebPublicDashboard(
        currentIndex: _currentIndex,
        themeMode: widget.themeMode,
        onThemeModeChanged: widget.onThemeModeChanged,
        fraternityToShow: _selectedFraternity,
        serviceToShow: _selectedService,
        onNavigate: (index) {
          setState(() {
            _currentIndex = index;
            if (index != 0) {
              _selectedFraternity = null;
              _selectedService = null;
            }
          });
        },
        onViewFraternity: _showFraternityOnMap,
        onViewService: _showServiceOnMap,
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: List<Widget>.generate(5, (index) {
          if (index == _currentIndex) {
            return _currentPage(index);
          }
          return _pages[index] ?? const SizedBox.shrink();
        }),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type:
            BottomNavigationBarType.fixed, // Necesario para más de 3 elementos
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.publicSurfaceDark
            : AppColors.publicSurfaceLight,
        selectedItemColor: AppColors.publicGreen,
        unselectedItemColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.publicMutedDark
            : AppColors.publicMutedLight,
        elevation: 12,
        onTap: (index) {
          setState(() {
            _currentIndex = index;

            if (index != 0) {
              _selectedFraternity = null;
              _selectedService = null;
            }
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            label: 'Mapa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none_rounded),
            label: 'Avisos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Perfil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'Fraternidades',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.health_and_safety_outlined),
            label: 'Servicios',
          ),
        ],
      ),
    );
  }

  Widget _currentPage(int index) {
    if (index == 0) {
      return MapScreen(
        fraternityToShow: _selectedFraternity,
        serviceToShow: _selectedService,
      );
    }
    if (index == 2) {
      return ProfileScreen(
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
      onNavigate: _navigateTo,
      );
    }

    return _pages[index] ??= switch (index) {
      1 => const NotificationsScreen(),
      3 => FraternitiesScreen(onViewOnMap: _showFraternityOnMap),
      4 => ServicesScreen(onServiceSelected: _showServiceOnMap),
      _ => const SizedBox.shrink(),
    };
  }

  void _showFraternityOnMap(FraternityModel fraternity) {
    setState(() {
      _selectedFraternity = fraternity;
      _selectedService = null;
      _currentIndex = 0;
    });
  }

  void _showServiceOnMap(MapServiceLocation service) {
    setState(() {
      _selectedService = service;
      _selectedFraternity = null;
      _currentIndex = 0;
    });
  }

  void _navigateTo(int index) {
    setState(() {
      _currentIndex = index;
      if (index != 0) {
        _selectedFraternity = null;
        _selectedService = null;
      }
    });
  }
}
