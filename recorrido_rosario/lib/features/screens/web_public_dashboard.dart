import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:recorrido_rosario/core/theme/app_theme.dart';
import 'package:recorrido_rosario/data/models/fraternity_model.dart';
import 'package:recorrido_rosario/features/fraternities/providers/fraternities_provider.dart';
import 'package:recorrido_rosario/features/map/providers/tracker_locations_provider.dart';
import 'package:recorrido_rosario/features/map/providers/map_route_provider.dart';
import 'package:recorrido_rosario/features/map/screens/fraternities_screen.dart';
import 'package:recorrido_rosario/features/map/screens/map_screen.dart';
import 'package:recorrido_rosario/features/map/screens/notifications_screen.dart';
import 'package:recorrido_rosario/features/map/screens/profile_screen.dart';
import 'package:recorrido_rosario/features/map/screens/services_screen.dart';

class WebPublicDashboard extends StatelessWidget {
  const WebPublicDashboard({
    super.key,
    required this.currentIndex,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.fraternityToShow,
    required this.serviceToShow,
    required this.onNavigate,
    required this.onViewFraternity,
    required this.onViewService,
  });

  final int currentIndex;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final FraternityModel? fraternityToShow;
  final MapServiceLocation? serviceToShow;
  final ValueChanged<int> onNavigate;
  final ValueChanged<FraternityModel> onViewFraternity;
  final ValueChanged<MapServiceLocation> onViewService;

  static const _destinations = [
    (index: 0, label: 'Mapa en vivo', icon: Icons.map_outlined),
    (index: 3, label: 'Fraternidades', icon: Icons.groups_outlined),
    (index: 4, label: 'Servicios', icon: Icons.place_outlined),
    (index: 1, label: 'Avisos', icon: Icons.notifications_none_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark
        ? AppColors.publicSurfaceDark
        : AppColors.publicSurfaceLight;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.publicBorderLight;

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.publicCanvasDark
          : AppColors.publicCanvasLight,
      body: Column(
        children: [
          Container(
            height: 72,
            decoration: BoxDecoration(
              color: surface,
              border: Border(bottom: BorderSide(color: border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.publicAccent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.church_rounded,
                    color: Color(0xFF123629),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'viacha',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    Text(
                      'EN VIVO',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF059669),
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 32),
                for (var index = 0; index < _destinations.length; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _WebNavButton(
                      label: _destinations[index].label,
                      icon: _destinations[index].icon,
                      selected: currentIndex == _destinations[index].index,
                      onPressed: () => onNavigate(_destinations[index].index),
                    ),
                  ),
                const Spacer(),
                Container(
                  width: 1,
                  height: 28,
                  color: border,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                IconButton(
                  tooltip: 'Perfil',
                  onPressed: () => onNavigate(2),
                  icon: const Icon(Icons.account_circle_outlined),
                ),
                TextButton(
                  onPressed: () => onNavigate(2),
                  child: const Text('Mi perfil'),
                ),
              ],
            ),
          ),
          Expanded(child: _buildCurrentPage(context)),
        ],
      ),
    );
  }

  Widget _buildCurrentPage(BuildContext context) {
    return switch (currentIndex) {
      0 => Row(
        children: [
          SizedBox(
            width: MediaQuery.sizeOf(context).width >= 1350 ? 350 : 315,
            child: _WebLivePanel(
              selectedFraternityId: fraternityToShow?.id,
              onSelect: onViewFraternity,
            ),
          ),
          Expanded(
            child: MapScreen(
              fraternityToShow: fraternityToShow,
              serviceToShow: serviceToShow,
              showHeader: false,
            ),
          ),
        ],
      ),
      1 => const NotificationsScreen(),
      2 => ProfileScreen(
        themeMode: themeMode,
        onThemeModeChanged: onThemeModeChanged,
        onNavigate: onNavigate,
      ),
      3 => FraternitiesScreen(onViewOnMap: onViewFraternity),
      4 => ServicesScreen(onServiceSelected: onViewService),
      _ => const SizedBox.shrink(),
    };
  }
}

class _WebNavButton extends StatelessWidget {
  const _WebNavButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = selected
        ? const Color(0xFF047857)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        backgroundColor: selected
            ? const Color(0xFF34D399).withValues(alpha: isDark ? 0.15 : 0.13)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _WebLivePanel extends ConsumerStatefulWidget {
  const _WebLivePanel({
    required this.selectedFraternityId,
    required this.onSelect,
  });

  final String? selectedFraternityId;
  final ValueChanged<FraternityModel> onSelect;

  @override
  ConsumerState<_WebLivePanel> createState() => _WebLivePanelState();
}

class _WebLivePanelState extends ConsumerState<_WebLivePanel> {
  final _searchController = TextEditingController();
  String _query = '';
  String _statusFilter = 'all';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String _statusLabel(String status) {
    return switch (status.toLowerCase()) {
      'pending' => 'Pendiente',
      'started' => 'En recorrido',
      'halfway' => 'Por llegar al palco',
      'finished' => 'Recorrido terminado',
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF17231D) : Colors.white;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE2E8E4);
    final primaryText = isDark
        ? const Color(0xFFE7F0EA)
        : const Color(0xFF17251D);
    final mutedText = isDark
        ? const Color(0xFFA5B5AA)
        : const Color(0xFF6B7A70);
    final fraternitiesAsync = ref.watch(fraternitiesProvider);
    final locationsAsync = ref.watch(trackerLocationsProvider);
    final latestLocationByFraternity = <String, TrackerLocation>{};
    for (final location in locationsAsync.valueOrNull ?? []) {
      latestLocationByFraternity.putIfAbsent(
        location.fraternityId,
        () => location,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(right: BorderSide(color: border)),
      ),
      child: fraternitiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'No se pudieron cargar las fraternidades: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (fraternities) {
          final sorted = [...fraternities]
            ..sort((left, right) => left.number.compareTo(right.number));
          final onlineCount = sorted.where((fraternity) {
            final location = latestLocationByFraternity[fraternity.id];
            final updatedAt = location?.updatedAt;
            final isInProgress =
                fraternity.status == 'started' ||
                fraternity.status == 'halfway';
            return isInProgress &&
                updatedAt != null &&
                DateTime.now().difference(updatedAt.toLocal()) <=
                    const Duration(seconds: 30);
          }).length;
          final filtered = sorted.where((fraternity) {
            final matchesQuery =
                _query.isEmpty ||
                fraternity.name.toLowerCase().contains(_query.toLowerCase()) ||
                fraternity.number.toString().contains(_query);
            final matchesStatus =
                _statusFilter == 'all' ||
                (_statusFilter == 'started'
                    ? fraternity.status == 'started' ||
                          fraternity.status == 'halfway'
                    : fraternity.status == _statusFilter);
            return matchesQuery && matchesStatus;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF34D399),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'SEGUIMIENTO EN VIVO',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: const Color(0xFF059669),
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Recorrido en vivo',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Encuentra y sigue a las fraternidades.',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: mutedText),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _WebStatCard(
                            label: 'Fraternidades',
                            value: '${sorted.length}',
                            color: const Color(0xFF34D399),
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WebStatCard(
                            label: 'En línea',
                            value: '$onlineCount',
                            color: const Color(0xFF84CC16),
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        _searchDebounce?.cancel();
                        _searchDebounce = Timer(
                          const Duration(milliseconds: 180),
                          () {
                            if (mounted) setState(() => _query = value);
                          },
                        );
                      },
                      decoration: InputDecoration(
                        hintText: 'Buscar fraternidad',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF213128)
                            : const Color(0xFFF5F8F5),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      children: [
                        _WebFilterChip(
                          label: 'Todas',
                          selected: _statusFilter == 'all',
                          onSelected: () =>
                              setState(() => _statusFilter = 'all'),
                        ),
                        _WebFilterChip(
                          label: 'En recorrido',
                          selected: _statusFilter == 'started',
                          onSelected: () =>
                              setState(() => _statusFilter = 'started'),
                        ),
                        _WebFilterChip(
                          label: 'Pendientes',
                          selected: _statusFilter == 'pending',
                          onSelected: () =>
                              setState(() => _statusFilter = 'pending'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: border),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 13, 20, 8),
                child: Row(
                  children: [
                    Text(
                      'FRATERNIDADES',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: mutedText,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${filtered.length}',
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: mutedText),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No hay resultados.',
                          style: TextStyle(color: mutedText),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          final fraternity = filtered[index];
                          final isSelected =
                              fraternity.id == widget.selectedFraternityId;
                          final location =
                              latestLocationByFraternity[fraternity.id];
                          final isOnline =
                              location?.updatedAt != null &&
                              DateTime.now().difference(
                                    location!.updatedAt!.toLocal(),
                                  ) <=
                                  const Duration(seconds: 30);
                          final isInProgress =
                              fraternity.status == 'started' ||
                              fraternity.status == 'halfway';
                          final canFollow = isInProgress && location != null;

                          return Material(
                            color: isSelected
                                ? const Color(
                                    0xFF34D399,
                                  ).withValues(alpha: isDark ? 0.12 : 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              onTap: canFollow
                                  ? () => widget.onSelect(fraternity)
                                  : null,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF34D399)
                                        : border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    _FraternityAvatar(
                                      fraternity: fraternity,
                                      isDark: isDark,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            fraternity.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: primaryText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: isOnline
                                                      ? const Color(0xFF34D399)
                                                      : mutedText,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Expanded(
                                                child: Text(
                                                  isOnline
                                                      ? 'En línea'
                                                      : _statusLabel(
                                                          fraternity.status,
                                                        ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: mutedText,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canFollow)
                                      Icon(
                                        Icons.chevron_right,
                                        color: mutedText,
                                        size: 20,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WebStatCard extends StatelessWidget {
  const _WebStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
  });

  final String label;
  final String value;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.1),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: isDark ? const Color(0xFFA3E635) : const Color(0xFF047857),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? const Color(0xFFA5B5AA) : const Color(0xFF6B7A70),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _WebFilterChip extends StatelessWidget {
  const _WebFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      labelStyle: TextStyle(
        fontSize: 11,
        color: selected ? const Color(0xFF123629) : null,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      selectedColor: const Color(0xFF34D399),
    );
  }
}

class _FraternityAvatar extends StatelessWidget {
  const _FraternityAvatar({required this.fraternity, required this.isDark});

  final FraternityModel fraternity;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final foreground = isDark
        ? const Color(0xFFA3E635)
        : const Color(0xFF047857);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFF34D399).withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(11),
      ),
      clipBehavior: Clip.antiAlias,
      child: fraternity.logoUrl == null
          ? Center(
              child: Text(
                '${fraternity.number}',
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            )
          : Image.network(
              fraternity.logoUrl!,
              fit: BoxFit.cover,
              cacheWidth: 96,
              filterQuality: FilterQuality.low,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.groups_outlined, color: foreground, size: 20),
            ),
    );
  }
}
