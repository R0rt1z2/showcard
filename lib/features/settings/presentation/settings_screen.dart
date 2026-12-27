import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/config/app_config.dart';
import '../../../core/models/app_settings.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/studio_header.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../discovery/application/content_providers.dart';
import '../../discovery/domain/media_provider.dart';
import '../application/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      backgroundColor: ShowcardTokens.canvas,
      body: StudioBackdrop(
        tint: const [
          ShowcardTokens.periwinkle,
          ShowcardTokens.lavender,
          ShowcardTokens.coral,
        ],
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  const StudioHeader(title: 'Settings', horizontalPadding: 20),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 150),
                          sliver: SliverList.list(
                            children: [
                              const SizedBox(height: 12),
                              const SectionHeader('Appearance'),
                              const SizedBox(height: 12),
                              SurfaceCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Accent color',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      children: [
                                        for (final option
                                            in AccentPalette.options)
                                          _AccentSwatch(
                                            option: option,
                                            selected:
                                                settings.accentColorValue ==
                                                option.colorValue,
                                            onTap: () => controller.change(
                                              (s) => s.copyWith(
                                                accentColorValue:
                                                    option.colorValue,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 26),
                              const SectionHeader('Export'),
                              const SizedBox(height: 12),
                              SurfaceCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Default export format',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final format
                                            in ExportFormat.values)
                                          ChoiceChip(
                                            label: Text(format.label),
                                            selected:
                                                settings.defaultExportFormat ==
                                                format,
                                            onSelected: (_) =>
                                                controller.change(
                                                  (s) => s.copyWith(
                                                    defaultExportFormat: format,
                                                  ),
                                                ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'PNG/JPG: 2160 px · MP4: 1080p',
                                      style: TextStyle(
                                        color: ShowcardTokens.muted,
                                        fontSize: 14,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 26),
                              const SectionHeader('Behavior'),
                              const SizedBox(height: 12),
                              SurfaceCard(
                                child: Column(
                                  children: [
                                    SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(
                                        'Haptics',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      value: settings.hapticsEnabled,
                                      onChanged: (value) => controller.change(
                                        (s) =>
                                            s.copyWith(hapticsEnabled: value),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 26),
                              const SectionHeader('Provider status'),
                              const SizedBox(height: 12),
                              _ProviderStatusCard(
                                listenBrainzActive: settings
                                    .listenBrainzUsername
                                    .trim()
                                    .isNotEmpty,
                                lastFmActive: settings.lastFmUsername
                                    .trim()
                                    .isNotEmpty,
                              ),
                              const SizedBox(height: 26),
                              const SectionHeader('Music sources'),
                              const SizedBox(height: 12),
                              const _MusicSourcesCard(),
                              const SizedBox(height: 26),
                              const SizedBox(height: 26),
                              FutureBuilder<PackageInfo>(
                                future: PackageInfo.fromPlatform(),
                                builder: (context, snapshot) {
                                  final fullVersion =
                                      snapshot.data?.version ?? '2.0.0';
                                  final parts = fullVersion.split('.');
                                  final version = parts.length >= 2
                                      ? '${parts[0]}.${parts[1]}'
                                      : fullVersion;
                                  return Column(
                                    children: [
                                      const Text(
                                        'SHOWCARD',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily:
                                              ShowcardType.displayFamily,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 3.2,
                                          color: ShowcardTokens.text,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'v$version',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: ShowcardTokens.muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MusicSourcesCard extends ConsumerStatefulWidget {
  const _MusicSourcesCard();

  @override
  ConsumerState<_MusicSourcesCard> createState() => _MusicSourcesCardState();
}

class _MusicSourcesCardState extends ConsumerState<_MusicSourcesCard> {
  late final TextEditingController _listenBrainz;
  late final TextEditingController _lastFm;
  bool _savingListenBrainz = false;
  bool _savingLastFm = false;
  String? _listenBrainzError;
  String? _lastFmError;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appSettingsProvider);
    _listenBrainz = TextEditingController(text: settings.listenBrainzUsername);
    _lastFm = TextEditingController(text: settings.lastFmUsername);
  }

  @override
  void dispose() {
    _listenBrainz.dispose();
    _lastFm.dispose();
    super.dispose();
  }

  Future<void> _save({required bool listenBrainz}) async {
    if (listenBrainz ? _savingListenBrainz : _savingLastFm) return;
    FocusScope.of(context).unfocus();
    final field = listenBrainz ? _listenBrainz : _lastFm;
    final label = listenBrainz ? 'ListenBrainz' : 'Last.fm';
    final name = field.text.trim().replaceFirst(RegExp(r'^@+'), '');

    if (name.isEmpty) {
      await ref
          .read(settingsControllerProvider.notifier)
          .change(
            (s) => listenBrainz
                ? s.copyWith(listenBrainzUsername: '')
                : s.copyWith(lastFmUsername: ''),
          );
      if (!mounted) return;
      setState(() {
        if (listenBrainz) {
          _listenBrainzError = null;
        } else {
          _lastFmError = null;
        }
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$label username removed.')));
      return;
    }

    field.text = name;
    setState(() {
      if (listenBrainz) {
        _savingListenBrainz = true;
        _listenBrainzError = null;
      } else {
        _savingLastFm = true;
        _lastFmError = null;
      }
    });

    try {
      if (listenBrainz) {
        await ref.read(listenBrainzProvider).recentListens(name, count: 1);
      } else {
        await ref.read(lastFmServiceProvider).recentTracks(name, count: 1);
      }
      await ref
          .read(settingsControllerProvider.notifier)
          .change(
            (s) => listenBrainz
                ? s.copyWith(listenBrainzUsername: name)
                : s.copyWith(lastFmUsername: name),
          );
      if (!mounted) return;
      setState(() {
        if (listenBrainz) {
          _savingListenBrainz = false;
        } else {
          _savingLastFm = false;
        }
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$label username saved.')));
    } on MediaProviderException catch (error) {
      if (!mounted) return;
      setState(() {
        if (listenBrainz) {
          _savingListenBrainz = false;
          _listenBrainzError = error.message;
        } else {
          _savingLastFm = false;
          _lastFmError = error.message;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (listenBrainz) {
          _savingListenBrainz = false;
          _listenBrainzError =
              'ListenBrainz could not be reached. Check your connection.';
        } else {
          _savingLastFm = false;
          _lastFmError = 'Last.fm could not be reached. Check your connection.';
        }
      });
    }
  }

  void _clear({required bool listenBrainz}) {
    final field = listenBrainz ? _listenBrainz : _lastFm;
    field.clear();
    setState(() {
      if (listenBrainz) {
        _listenBrainzError = null;
      } else {
        _lastFmError = null;
      }
    });
    ref
        .read(settingsControllerProvider.notifier)
        .change(
          (s) => listenBrainz
              ? s.copyWith(listenBrainzUsername: '')
              : s.copyWith(lastFmUsername: ''),
        );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final accent = Theme.of(context).colorScheme.primary;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.headphones_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent scrobbles',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              const _StateChip(ready: true, label: 'No key needed'),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Saved locally and used for recent tracks.',
            style: TextStyle(color: ShowcardTokens.muted, fontSize: 14),
          ),
          const SizedBox(height: 18),
          _UsernameSource(
            title: 'ListenBrainz',
            description: 'Recent listens from your public profile.',
            controller: _listenBrainz,
            hint: 'ListenBrainz username',
            active: settings.listenBrainzUsername.trim().isNotEmpty,
            loading: _savingListenBrainz,
            error: _listenBrainzError,
            onSave: () => _save(listenBrainz: true),
            onClear: () => _clear(listenBrainz: true),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _UsernameSource(
            title: 'Last.fm',
            description: 'Recent scrobbles from your public profile.',
            controller: _lastFm,
            hint: 'Last.fm username',
            active: settings.lastFmUsername.trim().isNotEmpty,
            loading: _savingLastFm,
            error: _lastFmError,
            onSave: () => _save(listenBrainz: false),
            onClear: () => _clear(listenBrainz: false),
          ),
        ],
      ),
    );
  }
}

class _UsernameSource extends StatelessWidget {
  const _UsernameSource({
    required this.title,
    required this.description,
    required this.controller,
    required this.hint,
    required this.active,
    required this.loading,
    required this.error,
    required this.onSave,
    required this.onClear,
  });
  final String title;
  final String description;
  final TextEditingController controller;
  final String hint;
  final bool active;
  final bool loading;
  final String? error;
  final VoidCallback onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            _StateChip(ready: active, label: active ? 'Active' : 'Off'),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: const TextStyle(
            color: ShowcardTokens.muted,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => onSave(),
                decoration: InputDecoration(isDense: true, hintText: hint),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: loading ? null : onSave,
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
            if (active) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Remove username',
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                onPressed: onClear,
              ),
            ],
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(
            error!,
            style: const TextStyle(
              color: ShowcardTokens.coral,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.ready, required this.label});
  final bool ready;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: ready
            ? Colors.white.withValues(alpha: 0.1)
            : ShowcardTokens.raised,
        borderRadius: BorderRadius.circular(ShowcardTokens.radiusPill),
        border: Border.all(
          color: ready ? ShowcardTokens.lineStrong : ShowcardTokens.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ready ? ShowcardTokens.success : ShowcardTokens.faint,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: ready ? ShowcardTokens.text : ShowcardTokens.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderStatusCard extends StatelessWidget {
  const _ProviderStatusCard({
    required this.listenBrainzActive,
    required this.lastFmActive,
  });
  final bool listenBrainzActive;
  final bool lastFmActive;

  @override
  Widget build(BuildContext context) {
    final providers = <(String, String, bool, String)>[
      (
        'TMDB',
        'Movies & series catalog',
        AppConfig.hasTmdb,
        AppConfig.hasTmdb ? 'Active' : 'Unavailable',
      ),
      (
        'IGDB',
        'Games catalog',
        AppConfig.hasIgdb,
        AppConfig.hasIgdb ? 'Active' : 'Unavailable',
      ),
      (
        'Spotify',
        'Link import (paste a Spotify link)',
        AppConfig.hasSpotify,
        AppConfig.hasSpotify ? 'Active' : 'Unavailable',
      ),
      ('iTunes & Deezer', 'Music catalog', true, 'Active'),
      (
        'ListenBrainz',
        'Recent scrobbles from a public profile',
        true,
        listenBrainzActive ? 'Active' : 'Available',
      ),
      (
        'Last.fm',
        'Recent scrobbles from a public profile',
        true,
        lastFmActive ? 'Active' : 'Available',
      ),
    ];
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < providers.length; i++) ...[
            if (i > 0) const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        providers[i].$1,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        providers[i].$2,
                        style: const TextStyle(
                          color: ShowcardTokens.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                _StateChip(ready: providers[i].$3, label: providers[i].$4),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
              border: Border.all(color: ShowcardTokens.line),
            ),
            child: const Text(
              'Built-in catalogs and music sources are ready out of the box. ListenBrainz and Last.fm switch to Active only after a profile username is verified and saved below.',
              style: TextStyle(
                color: ShowcardTokens.muted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccentSwatch extends StatelessWidget {
  const _AccentSwatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });
  final AccentOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(option.colorValue);
    return Tooltip(
      message: option.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: ShowcardTokens.raised,
            borderRadius: BorderRadius.circular(ShowcardTokens.radiusMedium),
            border: Border.all(
              color: selected ? ShowcardTokens.text : ShowcardTokens.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Center(
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: ShowcardTokens.accentInk,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
