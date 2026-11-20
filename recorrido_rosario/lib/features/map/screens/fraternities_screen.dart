import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/fraternity_model.dart';
import '../../fraternities/providers/fraternities_provider.dart';
import '../providers/public_preferences_provider.dart';
import '../providers/tracker_locations_provider.dart';

class FraternitiesScreen extends ConsumerStatefulWidget {
  const FraternitiesScreen({super.key, required this.onViewOnMap});

  final ValueChanged<FraternityModel> onViewOnMap;

  @override
  ConsumerState<FraternitiesScreen> createState() => _FraternitiesScreenState();
}

class _FraternitiesScreenState extends ConsumerState<FraternitiesScreen> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  String _query = '';
  String _category = 'Todas';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark
        ? AppColors.publicTextDark
        : AppColors.publicTextLight;
    final muted = isDark
        ? AppColors.publicMutedDark
        : AppColors.publicMutedLight;
    final surface = isDark
        ? AppColors.publicSurfaceDark
        : AppColors.publicSurfaceLight;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.publicBorderLight;
    final fraternitiesAsync = ref.watch(fraternitiesProvider);
    final followedIds = ref.watch(followedFraternitiesProvider);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.publicCanvasDark
          : AppColors.publicCanvasLight,
      appBar: AppBar(
        titleSpacing: 20,
        backgroundColor: surface,
        foregroundColor: foreground,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fraternidades',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              'Danza, memoria y comunidad',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Buscar fraternidad',
            onPressed: () {
              _searchFocusNode.requestFocus();
            },
            icon: const Icon(Icons.search_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: fraternitiesAsync.when(
        loading: () => const _FraternityListSkeleton(),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudieron cargar las fraternidades: $error',
              textAlign: TextAlign.center,
              style: TextStyle(color: foreground),
            ),
          ),
        ),
        data: (fraternities) {
          final sorted = [...fraternities]
            ..sort((left, right) => left.number.compareTo(right.number));
          final filtered = sorted
              .where((fraternity) {
                final query = _normalize(_query.trim());
                final searchable =
                    '${fraternity.name} ${fraternity.description ?? ''}';
                final matchesQuery =
                    query.isEmpty || _normalize(searchable).contains(query);
                final matchesCategory =
                    _category == 'Todas' ||
                    _normalize(searchable).contains(_normalize(_category));
                return matchesQuery && matchesCategory;
              })
              .toList(growable: false);

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CultureBanner(isDark: isDark),
                      const SizedBox(height: 13),
                      TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        onChanged: (value) {
                          _searchDebounce?.cancel();
                          _searchDebounce = Timer(
                            const Duration(milliseconds: 180),
                            () {
                              if (mounted) setState(() => _query = value);
                            },
                          );
                        },
                        style: TextStyle(color: foreground, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Busca una fraternidad o danza',
                          hintStyle: TextStyle(color: muted, fontSize: 12),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: muted,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: surface,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide(color: border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: BorderSide(color: border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: AppColors.publicGreen,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final category in const [
                              'Todas',
                              'Morenada',
                              'Caporales',
                              'Tinku',
                            ]) ...[
                              _FraternityFilterChip(
                                label: category,
                                selected: _category == category,
                                isDark: isDark,
                                onTap: () =>
                                    setState(() => _category = category),
                              ),
                              const SizedBox(width: 7),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text(
                            'Conoce y sigue',
                            style: TextStyle(
                              color: foreground,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${filtered.length} fraternidades',
                            style: TextStyle(color: muted, fontSize: 10),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (filtered.isEmpty)
                        _EmptyFraternities(
                          isDark: isDark,
                          hasSearch: _query.isNotEmpty || _category != 'Todas',
                        )
                      else
                        for (final fraternity in filtered)
                          _FraternityCard(
                            fraternity: fraternity,
                            followed: followedIds.contains(fraternity.id),
                            isDark: isDark,
                            foreground: foreground,
                            muted: muted,
                            surface: surface,
                            border: border,
                            onToggleFollow: () {
                              final next = {...followedIds};
                              if (!next.add(fraternity.id)) {
                                next.remove(fraternity.id);
                              }
                              ref
                                      .read(
                                        followedFraternitiesProvider.notifier,
                                      )
                                      .state =
                                  next;
                            },
                            onOpen: () => _showFraternityDetails(fraternity),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showFraternityDetails(FraternityModel fraternity) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark
          ? AppColors.publicSurfaceDark
          : AppColors.publicSurfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final foreground = isDark
            ? AppColors.publicTextDark
            : AppColors.publicTextLight;
        final muted = isDark
            ? AppColors.publicMutedDark
            : AppColors.publicMutedLight;
        return Consumer(
          builder: (context, ref, _) {
            final locations =
                ref.watch(trackerLocationsProvider).valueOrNull ?? [];
            final isInProgress =
                fraternity.status == 'started' ||
                fraternity.status == 'halfway';
            final hasLiveLocation = locations.any(
              (location) => location.fraternityId == fraternity.id,
            );
            final canViewOnMap = isInProgress && hasLiveLocation;
            final buttonLabel = switch (fraternity.status) {
              'finished' => 'Recorrido finalizado',
              'pending' => 'Aún no inicia el recorrido',
              _ =>
                hasLiveLocation
                    ? 'Ver en el mapa'
                    : 'Ubicación en vivo no disponible',
            };

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: muted.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      fraternity.name,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      fraternity.description?.trim().isNotEmpty == true
                          ? fraternity.description!
                          : 'Aún no hay una reseña publicada para esta fraternidad.',
                      style: TextStyle(color: muted, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _statusLabel(fraternity.status),
                      style: const TextStyle(
                        color: AppColors.publicGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: canViewOnMap
                            ? () {
                                Navigator.of(context).pop();
                                widget.onViewOnMap(fraternity);
                              }
                            : null,
                        icon: const Icon(Icons.map_outlined),
                        label: Text(buttonLabel),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');
}

class _CultureBanner extends StatelessWidget {
  const _CultureBanner({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 148,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF1E5B42), Color(0xFF092C24)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -34,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: -34,
            child: Icon(
              Icons.emoji_people_rounded,
              size: 148,
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 120, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'CULTURA QUE NOS MUEVE',
                  style: TextStyle(
                    color: const Color(0xFF9DE8BC),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Detrás de cada paso,\nuna historia.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    height: 1.08,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Descubre las danzas  ↗',
                  style: TextStyle(color: Color(0xFFD8EBDD), fontSize: 10),
                ),
              ],
            ),
          ),
          if (!isDark)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.04),
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FraternityCard extends StatelessWidget {
  const _FraternityCard({
    required this.fraternity,
    required this.followed,
    required this.isDark,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onToggleFollow,
    required this.onOpen,
  });

  final FraternityModel fraternity;
  final bool followed;
  final bool isDark;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onToggleFollow;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final category = _categoryName(fraternity.name);
    final statusColor = switch (fraternity.status.toLowerCase()) {
      'started' || 'halfway' => AppColors.publicGreen,
      'finished' => muted,
      _ => const Color(0xFFD28B35),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FraternityAvatar(fraternity: fraternity, isDark: isDark),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fraternity.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$category · ${_statusLabel(fraternity.status)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: followed ? 'Dejar de seguir' : 'Seguir fraternidad',
                visualDensity: VisualDensity.compact,
                onPressed: onToggleFollow,
                icon: Icon(
                  followed
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: followed ? AppColors.publicGreen : muted,
                  size: 20,
                ),
              ),
            ],
          ),
          if (fraternity.description?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              fraternity.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: muted, fontSize: 10, height: 1.35),
            ),
          ],
          const SizedBox(height: 11),
          InkWell(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  const Text(
                    'Ver historia y ficha',
                    style: TextStyle(
                      color: AppColors.publicGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.publicGreen,
                    size: 14,
                  ),
                  const Spacer(),
                  Icon(Icons.circle, size: 7, color: statusColor),
                  const SizedBox(width: 4),
                  Text(
                    _statusLabel(fraternity.status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FraternityAvatar extends StatelessWidget {
  const _FraternityAvatar({required this.fraternity, required this.isDark});

  final FraternityModel fraternity;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final logoUrl = fraternity.logoUrl;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF294538) : const Color(0xFFEAF1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl == null || logoUrl.isEmpty
          ? Center(
              child: Text(
                _initials(fraternity.name),
                style: const TextStyle(
                  color: AppColors.publicGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : Image.network(
              logoUrl,
              fit: BoxFit.cover,
              cacheWidth: 96,
              filterQuality: FilterQuality.low,
              errorBuilder: (_, __, ___) => Center(
                child: Text(
                  _initials(fraternity.name),
                  style: const TextStyle(
                    color: AppColors.publicGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
    );
  }
}

class _FraternityListSkeleton extends StatelessWidget {
  const _FraternityListSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).brightness == Brightness.dark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => Container(
        height: 76,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

class _FraternityFilterChip extends StatelessWidget {
  const _FraternityFilterChip({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.publicGreen,
      backgroundColor: isDark
          ? AppColors.publicSurfaceDark
          : AppColors.publicSurfaceLight,
      side: BorderSide(
        color: selected ? AppColors.publicGreen : AppColors.publicBorderLight,
      ),
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : (isDark ? AppColors.publicTextDark : AppColors.publicTextLight),
        fontSize: 10,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

class _EmptyFraternities extends StatelessWidget {
  const _EmptyFraternities({required this.isDark, required this.hasSearch});

  final bool isDark;
  final bool hasSearch;

  @override
  Widget build(BuildContext context) {
    final muted = isDark
        ? AppColors.publicMutedDark
        : AppColors.publicMutedLight;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 18),
      child: Column(
        children: [
          Icon(Icons.groups_2_outlined, color: muted, size: 32),
          const SizedBox(height: 10),
          Text(
            hasSearch
                ? 'No encontramos fraternidades con esos filtros.'
                : 'No hay fraternidades registradas todavía.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

String _statusLabel(String status) {
  return switch (status.toLowerCase()) {
    'pending' => 'Pendiente de inicio',
    'started' => 'En recorrido',
    'halfway' => 'Por llegar al palco',
    'finished' => 'Recorrido terminado',
    _ => status,
  };
}

String _categoryName(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('morenada')) return 'Morenada';
  if (normalized.contains('caporal')) return 'Caporales';
  if (normalized.contains('tinku')) return 'Tinku';
  return 'Danza folklórica';
}

String _initials(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  if (words.isEmpty || words.first.isEmpty) return 'FR';
  if (words.length == 1) return words.first.substring(0, 1).toUpperCase();
  return '${words.first[0]}${words[1][0]}'.toUpperCase();
}
