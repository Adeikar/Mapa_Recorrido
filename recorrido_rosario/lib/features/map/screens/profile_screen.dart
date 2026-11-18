import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/tracker_login_screen.dart';
import '../../fraternities/providers/fraternities_provider.dart';
import '../providers/public_preferences_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onNavigate,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<int> onNavigate;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _hasSession = false;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    final auth = Supabase.instance.client.auth;
    _hasSession = auth.currentSession != null;
    _authSubscription = auth.onAuthStateChange.listen((authState) {
      if (mounted) setState(() => _hasSession = authState.session != null);
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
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
    final followedIds = ref.watch(followedFraternitiesProvider);
    final fraternities = ref.watch(fraternitiesProvider).valueOrNull ?? [];
    final followedNames = fraternities
        .where((fraternity) => followedIds.contains(fraternity.id))
        .map((fraternity) => fraternity.name)
        .toList(growable: false);
    final notificationsEnabled = ref.watch(publicNotificationsEnabledProvider);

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
              'Mi perfil',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              'Tu forma de vivir la entrada',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                height: 28,
                alignment: Alignment.center,
                color: isDark
                    ? const Color(0xFF1E382B)
                    : const Color(0xFFE7F3E9),
                child: Text(
                  'VISITANTE · No necesitas crear una cuenta',
                  style: TextStyle(
                    color: isDark
                        ? AppColors.publicAccent
                        : AppColors.publicGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.25,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _surfaceCard(
                          surface: surface,
                          border: border,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF34D399,
                                ).withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.publicGreen,
                              ),
                            ),
                            title: Text(
                              _hasSession
                                  ? 'Acceso de rastreador activo'
                                  : '¡Hola, visitante!',
                              style: TextStyle(
                                color: foreground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              _hasSession
                                  ? 'Módulo de control'
                                  : 'Explorando sin cuenta',
                              style: TextStyle(color: muted, fontSize: 12),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: muted,
                            ),
                            onTap: _openTrackerLogin,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Apariencia',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'El mismo recorrido. Tu luz preferida.',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 10),
                        _surfaceCard(
                          surface: surface,
                          border: border,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                for (final mode in const [
                                  ThemeMode.light,
                                  ThemeMode.dark,
                                  ThemeMode.system,
                                ])
                                  Expanded(
                                    child: _AppearanceOption(
                                      mode: mode,
                                      selected: widget.themeMode == mode,
                                      isDark: isDark,
                                      onTap: () =>
                                          widget.onThemeModeChanged(mode),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        _surfaceCard(
                          surface: surface,
                          border: border,
                          child: Column(
                            children: [
                              _PreferenceTile(
                                icon: Icons.favorite_border_rounded,
                                title: 'Fraternidades que sigo',
                                subtitle: followedNames.isEmpty
                                    ? 'Explora y guarda tus favoritas'
                                    : followedNames.take(2).join(' · '),
                                trailing: Text(
                                  '${followedIds.length}',
                                  style: const TextStyle(
                                    color: AppColors.publicGreen,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                foreground: foreground,
                                muted: muted,
                                onTap: () => widget.onNavigate(3),
                              ),
                              Divider(height: 1, color: border, indent: 54),
                              _PreferenceTile(
                                icon: Icons.notifications_none_rounded,
                                title: 'Notificaciones',
                                subtitle: 'Seguimiento y servicios',
                                foreground: foreground,
                                muted: muted,
                                trailing: Switch.adaptive(
                                  value: notificationsEnabled,
                                  activeColor: AppColors.publicGreen,
                                  onChanged: (value) =>
                                      ref
                                              .read(
                                                publicNotificationsEnabledProvider
                                                    .notifier,
                                              )
                                              .state =
                                          value,
                                ),
                                onTap: () =>
                                    ref
                                            .read(
                                              publicNotificationsEnabledProvider
                                                  .notifier,
                                            )
                                            .state =
                                        !notificationsEnabled,
                              ),
                              Divider(height: 1, color: border, indent: 54),
                              _PreferenceTile(
                                icon: Icons.shield_outlined,
                                title: 'Privacidad y permisos',
                                subtitle: 'Controla lo que compartes',
                                foreground: foreground,
                                muted: muted,
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: muted,
                                ),
                                onTap: _showPrivacyInfo,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openTrackerLogin,
                            icon: const Icon(Icons.badge_outlined),
                            label: const Text('Acceso para rastreadores'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.publicGreen,
                              side: BorderSide(color: border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            'Viacha en vivo · Versión pública',
                            style: TextStyle(color: muted, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _surfaceCard({
    required Color surface,
    required Color border,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  void _showPrivacyInfo() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacidad y permisos'),
        content: const Text(
          'Puedes explorar el recorrido sin iniciar sesión. '
          'La ubicación de una fraternidad solo se comparte cuando su '
          'rastreador inicia el recorrido.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Entendido',
              style: TextStyle(
                color: isDark ? AppColors.publicAccent : AppColors.publicGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openTrackerLogin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const TrackerLoginScreen()),
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.foreground,
    required this.muted,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final Color foreground;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Icon(icon, color: AppColors.publicGreen, size: 21),
      title: Text(
        title,
        style: TextStyle(
          color: foreground,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: muted, fontSize: 10),
      ),
      trailing: trailing,
    );
  }
}

class _AppearanceOption extends StatelessWidget {
  const _AppearanceOption({
    required this.mode,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final ThemeMode mode;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isModeDark = mode == ThemeMode.dark;
    final previewBackground = mode == ThemeMode.system
        ? (isDark ? const Color(0xFF182A22) : const Color(0xFFF0F6F0))
        : isModeDark
        ? const Color(0xFF182A22)
        : const Color(0xFFF0F6F0);
    final leftDark = isModeDark;
    final rightDark = mode == ThemeMode.system || isModeDark;

    return Semantics(
      button: true,
      selected: selected,
      label: _label(mode),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 50,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: previewBackground,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: selected
                        ? AppColors.publicGreen
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: leftDark
                              ? const Color(0xFF294538)
                              : const Color(0xFFDCEBDD),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: rightDark
                              ? const Color(0xFF0F1D16)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _label(mode),
                style: TextStyle(
                  color: selected
                      ? AppColors.publicGreen
                      : (isDark
                            ? AppColors.publicMutedDark
                            : AppColors.publicMutedLight),
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _label(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'Claro',
      ThemeMode.dark => 'Oscuro',
      ThemeMode.system => 'Sistema',
    };
  }
}
