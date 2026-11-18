import 'package:flutter/material.dart';
import 'package:recorrido_rosario/features/screens/main_navigation_screen.dart';
import 'package:recorrido_rosario/core/theme/app_theme.dart';
import 'package:recorrido_rosario/features/map/screens/map_screen.dart';

class ViachaApp extends StatefulWidget {
  const ViachaApp({super.key});

  @override
  State<ViachaApp> createState() => _ViachaAppState();
}

class _ViachaAppState extends State<ViachaApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Entrada del Rosario',
      debugShowCheckedModeBanner: false,

      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,

      home: MainNavigationScreen(
        themeMode: _themeMode,
        onThemeModeChanged: (themeMode) {
          setState(() => _themeMode = themeMode);
        },
      ),
    );
  }
}

class ResponsiveMainLayout extends StatelessWidget {
  const ResponsiveMainLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    bool isDesktop = screenWidth >= 850;

    if (isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 420,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    color: Theme.of(context).cardColor,
                    child: Row(
                      children: [
                        const Icon(Icons.church, color: Colors.green, size: 28),
                        const SizedBox(width: 10),
                        const Text(
                          'viacha EN VIVO',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  const Expanded(
                    child: Center(
                      child: Text('Panel de control y fraternidades (Web)'),
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(child: MapScreen()),
          ],
        ),
      );
    } else {
      return const Scaffold(body: MapScreen());
    }
  }
}
