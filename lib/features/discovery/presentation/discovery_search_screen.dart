import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/artwork.dart';
import '../../../shared/widgets/status_view.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../settings/application/settings_providers.dart';
import '../application/content_providers.dart';
import '../application/content_search_controller.dart';
import '../domain/media_provider.dart';
import 'media_detail_sheet.dart';

class DiscoverySearchScreen extends ConsumerStatefulWidget {
  const DiscoverySearchScreen({required this.slug, super.key});
  final String slug;

  @override
  ConsumerState<DiscoverySearchScreen> createState() =>
      _DiscoverySearchScreenState();
}

class _DiscoverySearchScreenState extends ConsumerState<DiscoverySearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  MediaKind? _kind;

  MediaCategory? get _category => MediaCategory.fromSlug(widget.slug);

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  void _submit(String value) {
    _debounce?.cancel();
    setState(() => _query = value.trim());
  }

  Future<void> _openItem(MediaItem item) async {
    final action = await showMediaDetailSheet(context, item);
    if (action == null || !mounted) return;
    await runMediaAction(context, ref, item, action);
  }

  @override
  Widget build(BuildContext context) {
    final category = _category;
    return Scaffold(
      appBar: AppBar(
        title: Text(category?.label ?? 'Discover'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: category == null
          ? const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nothing to search here',
              message: 'Open a category from the Discover hub.',
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ShowcardTokens.maxContentWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                  children: [
                    TextField(
                      controller: _controller,
                      onChanged: _onChanged,
                      onSubmitted: _submit,
                      textInputAction: TextInputAction.search,
                      autofocus: _query.isEmpty,
                      decoration: InputDecoration(
                        hintText: switch (category) {
                          MediaCategory.moviesAndSeries =>
                            'Search a movie or series',
                          MediaCategory.music =>
                            'Search a track, album or artist',
                          MediaCategory.games => 'Search a game',
                          MediaCategory.blankStudio => 'Search',
                        },
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _controller.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _controller.clear();
                                  _onChanged('');
                                },
                              ),
                      ),
                    ),
                    if (category == MediaCategory.moviesAndSeries) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _kind == null,
                            onSelected: (_) => setState(() => _kind = null),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Movies'),
                            selected: _kind == MediaKind.movie,
                            onSelected: (_) =>
                                setState(() => _kind = MediaKind.movie),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Series'),
                            selected: _kind == MediaKind.tvShow,
                            onSelected: (_) =>
                                setState(() => _kind = MediaKind.tvShow),
                          ),
                        ],
                      ),
                    ],
                    if (category == MediaCategory.music) ...[
                      const SizedBox(height: 14),
                      _RecentScrobblesCard(onFound: _openItem),
                    ],
                    const SizedBox(height: 16),
                    if (_query.isEmpty)
                      EmptyState(
                        icon: Icons.travel_explore_rounded,
                        title: 'Search ${category.label.toLowerCase()}',
                        message: category == MediaCategory.music
                            ? 'Search by title, album or artist. You can also load your recent scrobbles above.'
                            : 'Type at least two characters to search across the available sources.',
                      )
                    else
                      _Results(
                        query: _query,
                        category: category,
                        kind: _kind,
                        onOpen: _openItem,
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.query,
    required this.category,
    required this.kind,
    required this.onOpen,
  });
  final String query;
  final MediaCategory category;
  final MediaKind? kind;
  final ValueChanged<MediaItem> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = SearchQuery(category: category, text: query, kind: kind);
    final async = ref.watch(contentSearchProvider(search));
    return async.when(
      loading: () => const LoadingState(message: 'Searching sources…'),
      error: (error, _) => ErrorState(
        message: 'Search failed. Check your connection and try again.',
        onRetry: () => ref.read(contentSearchProvider(search).notifier).retry(),
      ),
      data: (state) {
        if (state.error != null) {
          return ErrorState(
            message: state.error!,
            onRetry: () =>
                ref.read(contentSearchProvider(search).notifier).retry(),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.notConfigured.isNotEmpty) ...[
              _Notice(
                icon: Icons.cloud_off_rounded,
                color: ShowcardTokens.muted,
                text:
                    'Unavailable right now: ${state.notConfigured.join(', ')}.',
              ),
              const SizedBox(height: 10),
            ],
            if (state.warnings.isNotEmpty) ...[
              _Notice(
                icon: Icons.warning_amber_rounded,
                color: ShowcardTokens.coral,
                text: state.warnings.join(' '),
              ),
              const SizedBox(height: 10),
            ],
            if (state.items.isEmpty)
              EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No results for “${state.query}”',
                message: state.warnings.isNotEmpty
                    ? 'Some sources could not be reached or were unavailable. Check the notices above, or try a shorter title or a different spelling.'
                    : state.notConfigured.isNotEmpty
                    ? 'Some sources for this category are unavailable right now. Try a different category or check your connection.'
                    : 'Try a shorter title or a different spelling.',
              )
            else ...[
              Text(
                '${state.items.length} result${state.items.length == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1000
                      ? 4
                      : (constraints.maxWidth >= 640 ? 3 : 2);
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: state.items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.66,
                    ),
                    itemBuilder: (context, index) => _MediaTile(
                      item: state.items[index],
                      onTap: () => onOpen(state.items[index]),
                    ),
                  );
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.item, required this.onTap});
  final MediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (item.kind) {
      MediaKind.movie || MediaKind.tvShow => Icons.movie_creation_outlined,
      MediaKind.music => Icons.album_outlined,
      MediaKind.game => Icons.sports_esports_outlined,
      MediaKind.other => Icons.image_outlined,
    };
    return PressableScale(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: item.kind == MediaKind.music ? 1 : 0.72,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: ShowcardTokens.shadowSoft,
                  ),
                  child: Artwork(
                    url: item.artworkUrl,
                    radius: 24,
                    fallbackIcon: icon,
                    fallbackLabel: item.title,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          Text(
            [
                  item.subtitle,
                  if (item.year.isNotEmpty) item.year,
                ].where((s) => s.isNotEmpty).join(' · ').isEmpty
                ? item.displayType
                : [
                    item.subtitle,
                    if (item.year.isNotEmpty) item.year,
                  ].where((s) => s.isNotEmpty).join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ShowcardTokens.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    borderColor: color.withValues(alpha: 0.35),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: ShowcardType.bodySmall.copyWith(
              color: ShowcardTokens.textSoft,
            ),
          ),
        ),
      ],
    ),
  );
}

enum _ScrobbleSource { listenBrainz, lastFm }

extension on _ScrobbleSource {
  String get label => switch (this) {
    _ScrobbleSource.listenBrainz => 'ListenBrainz',
    _ScrobbleSource.lastFm => 'Last.fm',
  };
}

class _RecentScrobblesCard extends ConsumerStatefulWidget {
  const _RecentScrobblesCard({required this.onFound});
  final ValueChanged<MediaItem> onFound;

  @override
  ConsumerState<_RecentScrobblesCard> createState() =>
      _RecentScrobblesCardState();
}

class _RecentScrobblesCardState extends ConsumerState<_RecentScrobblesCard> {
  _ScrobbleSource _source = _ScrobbleSource.listenBrainz;
  bool _loading = false;
  bool _hasLoaded = false;
  String? _error;
  String _loadedFor = '';
  List<MediaItem> _items = const [];

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appSettingsProvider);
    if (settings.listenBrainzUsername.trim().isEmpty &&
        settings.lastFmUsername.trim().isNotEmpty) {
      _source = _ScrobbleSource.lastFm;
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _selectSource(_ScrobbleSource source) {
    if (_source == source) return;
    setState(() {
      _source = source;
      _items = const [];
      _loadedFor = '';
      _hasLoaded = false;
      _error = null;
    });
  }

  Future<void> _load() async {
    final source = _source;
    final settings = ref.read(appSettingsProvider);
    final username =
        (source == _ScrobbleSource.listenBrainz
                ? settings.listenBrainzUsername
                : settings.lastFmUsername)
            .trim()
            .replaceFirst(RegExp(r'^@+'), '');
    if (username.isEmpty) {
      setState(
        () => _error = 'Add a ${source.label} username in Settings first.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = source == _ScrobbleSource.listenBrainz
          ? await ref
                .read(listenBrainzProvider)
                .recentListens(username, count: 10)
          : await ref
                .read(lastFmServiceProvider)
                .recentTracks(username, count: 10);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _items = items;
        _loadedFor = username;
        _hasLoaded = true;
      });
    } on MediaProviderException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
        _items = const [];
        _hasLoaded = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '${source.label} could not be reached.';
        _items = const [];
        _hasLoaded = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final settings = ref.watch(appSettingsProvider);
    final saved = _source == _ScrobbleSource.listenBrainz
        ? settings.listenBrainzUsername.trim()
        : settings.lastFmUsername.trim();
    final sourceName = _source.label;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Recent scrobbles',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Load your recent tracks from a public profile and turn any of them into a card. No key needed.',
            style: TextStyle(
              color: ShowcardTokens.muted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final source in _ScrobbleSource.values)
                ChoiceChip(
                  label: Text(source.label),
                  selected: _source == source,
                  onSelected: (_) => _selectSource(source),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: ShowcardTokens.raised,
              borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
              border: Border.all(color: ShowcardTokens.line),
            ),
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded, size: 18, color: accent),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    saved.isEmpty ? 'No profile saved' : '@$saved',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: saved.isEmpty
                          ? ShowcardTokens.muted
                          : ShowcardTokens.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _loading ? null : _load,
                  child: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Fetch'),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: ShowcardTokens.coral.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
                border: Border.all(
                  color: ShowcardTokens.coral.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  color: ShowcardTokens.coral,
                  fontSize: 13.5,
                  height: 1.35,
                ),
              ),
            ),
          ],
          if (_hasLoaded && _items.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'No recent scrobbles found for @$_loadedFor on $sourceName.',
              style: const TextStyle(
                color: ShowcardTokens.muted,
                fontSize: 13.5,
              ),
            ),
          ],
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'RECENT ON ${sourceName.toUpperCase()} · @${_loadedFor.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ShowcardType.eyebrow,
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < _items.length; i++) ...[
              if (i > 0) const Divider(height: 14),
              _ScrobbleTile(
                item: _items[i],
                onTap: () => widget.onFound(_items[i]),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ScrobbleTile extends StatelessWidget {
  const _ScrobbleTile({required this.item, required this.onTap});
  final MediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = [
      item.subtitle,
      item.overview,
    ].where((s) => s.isNotEmpty).join(' · ');
    return PressableScale(
      onTap: onTap,
      child: Row(
        children: [
          Artwork(
            url: item.artworkUrl,
            width: 46,
            height: 46,
            radius: 12,
            fallbackIcon: Icons.album_outlined,
            fadeIn: false,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail.isEmpty ? item.displayType : detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ShowcardTokens.muted,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: ShowcardTokens.muted,
          ),
        ],
      ),
    );
  }
}
