import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/media_item.dart';
import '../../../shared/theme/showcard_tokens.dart';
import '../../../shared/widgets/mesh_gradient.dart';
import '../../../shared/widgets/surface_card.dart';
import '../../../shared/widgets/studio_header.dart';
import '../application/content_providers.dart';
import '../domain/media_provider.dart';

class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: ShowcardTokens.canvas,
      body: StudioBackdrop(
        tint: const [
          ShowcardTokens.periwinkle,
          ShowcardTokens.pink,
          ShowcardTokens.lavender,
        ],
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ShowcardTokens.maxContentWidth,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  final hPad = wide
                      ? ShowcardTokens.gutterDesktop
                      : ShowcardTokens.gutterMobile;
                  final categories = const [
                    MediaCategory.moviesAndSeries,
                    MediaCategory.music,
                    MediaCategory.games,
                  ];
                  return Column(
                    children: [
                      StudioHeader(
                        title: 'Discover',
                        subtitle: 'Find a film, album or game',
                        horizontalPadding: hPad,
                      ),
                      Expanded(
                        child: CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(hPad, 10, hPad, 150),
                              sliver: SliverList.list(
                                children: [
                                  SizedBox(height: wide ? 16 : 12),
                                  if (wide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < categories.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const SizedBox(width: 16),
                                          Expanded(
                                            child: _CategoryHub(
                                              category: categories[i],
                                              seed: i,
                                              providers: ref.watch(
                                                categoryProvidersProvider(
                                                  categories[i],
                                                ),
                                              ),
                                              onTap: () => context.go(
                                                '/discover/${categories[i].slug}',
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    )
                                  else
                                    for (var i = 0; i < categories.length; i++)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12,
                                        ),
                                        child: _CategoryHub(
                                          category: categories[i],
                                          seed: i,
                                          providers: ref.watch(
                                            categoryProvidersProvider(
                                              categories[i],
                                            ),
                                          ),
                                          onTap: () => context.go(
                                            '/discover/${categories[i].slug}',
                                          ),
                                        ),
                                      ),
                                  SizedBox(height: wide ? 32 : 20),
                                  SurfaceCard(
                                    onTap: () => context.go('/'),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 16,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.link_rounded,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Have a link instead?',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              SizedBox(height: 3),
                                              Text(
                                                'Paste a Spotify, Apple Music, Deezer, YouTube or SoundCloud link on the home page to import it.',
                                                style: ShowcardType.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 18,
                                          color: ShowcardTokens.muted,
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
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryHub extends StatelessWidget {
  const _CategoryHub({
    required this.category,
    required this.providers,
    required this.onTap,
    this.seed = 0,
  });
  final MediaCategory category;
  final List<MediaProvider> providers;
  final VoidCallback onTap;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final (icon, blurb) = switch (category) {
      MediaCategory.moviesAndSeries => (
        Icons.movie_outlined,
        'Posters, ratings and release years for films and series.',
      ),
      MediaCategory.music => (
        Icons.album_outlined,
        'Tracks, albums and artists, plus recent scrobbles from ListenBrainz and Last.fm.',
      ),
      MediaCategory.games => (
        Icons.sports_esports_outlined,
        'Find a game by title and feature it on a collectible card.',
      ),
      MediaCategory.blankStudio => (
        Icons.tune_rounded,
        'Start from a template.',
      ),
    };
    final missing = providers.where((p) => !p.isConfigured).length;
    final ready = providers.where((p) => p.isConfigured).length;
    final status = missing == 0
        ? '$ready sources ready'
        : ready == 0
        ? 'Unavailable right now'
        : '$ready ready · $missing unavailable';
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: ShowcardTokens.panel,
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusLarge),
          border: Border.all(color: ShowcardTokens.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MeshIconBadge(icon: icon, size: 46, seed: seed, radius: 16),
                const Spacer(),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(color: ShowcardTokens.line),
                  ),
                  child: const Icon(
                    Icons.arrow_outward_rounded,
                    size: 16,
                    color: ShowcardTokens.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(category.label, style: ShowcardType.title(context, size: 21)),
            const SizedBox(height: 6),
            Text(
              blurb,
              style: ShowcardType.body.copyWith(
                color: ShowcardTokens.muted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(ShowcardTokens.radiusPill),
                border: Border.all(color: ShowcardTokens.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: missing == 0
                          ? ShowcardTokens.success
                          : ShowcardTokens.muted,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: ShowcardTokens.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
