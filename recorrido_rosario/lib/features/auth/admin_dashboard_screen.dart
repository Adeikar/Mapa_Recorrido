import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../map/providers/map_route_provider.dart';

part 'admin_dashboard/overview_page.dart';
part 'admin_dashboard/events_page.dart';
part 'admin_dashboard/fraternities_page.dart';
part 'admin_dashboard/trackers_page.dart';
part 'admin_dashboard/admin_crud_page.dart';
part 'admin_dashboard/routes_page.dart';
part 'admin_dashboard/notices_page.dart';
part 'admin_dashboard/admin_dashboard_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  bool? _isAdmin;
  Object? _accessError;

  static const _sections = [
    _AdminSection('Resumen', Icons.dashboard_outlined),
    _AdminSection('Eventos', Icons.event_outlined),
    _AdminSection('Fraternidades', Icons.groups_outlined),
    _AdminSection('Rastreadores', Icons.badge_outlined),
    _AdminSection('Rutas', Icons.route_outlined),
    _AdminSection('Avisos', Icons.notifications_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _verifyAdmin();
  }

  Future<void> _verifyAdmin() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isAdmin = false);
      return;
    }

    try {
      final result = await Supabase.instance.client
          .from('app_admins')
          .select('user_id')
          .eq('user_id', user.id)
          .maybeSingle();
      if (mounted) setState(() => _isAdmin = result != null);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _accessError = error;
          _isAdmin = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Widget _selectedPage() {
    return switch (_selectedIndex) {
      0 => const _OverviewPage(),
      1 => const _EventsPage(),
      2 => const _FraternitiesPage(),
      3 => const _TrackersPage(),
      4 => const _RoutesPage(),
      5 => const _NoticesPage(),
      _ => const _OverviewPage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.staffTheme(Theme.of(context)),
      child: Builder(builder: _buildDashboard),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    if (_isAdmin == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!_isAdmin!) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panel de administración')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 12),
                Text(
                  _accessError == null
                      ? 'Esta cuenta no tiene permisos de administrador.'
                      : 'No se pudo verificar el permiso: $_accessError',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _signOut,
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final isWide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E2538),
        title: Text(_sections[_selectedIndex].label),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() => _selectedIndex = index);
              },
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final section in _sections)
                  NavigationRailDestination(
                    icon: Icon(section.icon),
                    label: Text(section.label),
                  ),
              ],
            ),
          if (isWide) const VerticalDivider(width: 1),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: SizedBox(
                  width: double.infinity,
                  child: KeyedSubtree(
                    key: ValueKey(_selectedIndex),
                    child: _selectedPage(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: isWide
          ? null
          : Drawer(
              child: NavigationDrawer(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                  Navigator.of(context).pop();
                },
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(28, 16, 16, 8),
                    child: Text('Administración'),
                  ),
                  for (final section in _sections)
                    NavigationDrawerDestination(
                      icon: Icon(section.icon),
                      label: Text(section.label),
                    ),
                ],
              ),
            ),
    );
  }
}

class _AdminSection {
  const _AdminSection(this.label, this.icon);

  final String label;
  final IconData icon;
}
