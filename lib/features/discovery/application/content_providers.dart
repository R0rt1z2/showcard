import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../core/network/dio_provider.dart';
import '../data/clients/igdb_client.dart';
import '../data/clients/spotify_client.dart';
import '../data/providers/deezer_provider.dart';
import '../data/providers/igdb_provider.dart';
import '../data/providers/itunes_provider.dart';
import '../data/providers/lastfm_service.dart';
import '../data/providers/listenbrainz_service.dart';
import '../data/providers/spotify_provider.dart';
import '../data/providers/tmdb_provider.dart';
import '../domain/media_provider.dart';

final tmdbProvider = Provider<TmdbProvider>(
  (ref) => TmdbProvider(ref.watch(dioProvider)),
);
final itunesProvider = Provider<ItunesProvider>(
  (ref) => ItunesProvider(ref.watch(dioProvider)),
);
final deezerProvider = Provider<DeezerProvider>(
  (ref) => DeezerProvider(ref.watch(dioProvider)),
);
final spotifyClientProvider = Provider<SpotifyClient>(
  (ref) => SpotifyClient(ref.watch(dioProvider)),
);
final spotifyProvider = Provider<SpotifyProvider>(
  (ref) => SpotifyProvider(ref.watch(spotifyClientProvider)),
);
final igdbClientProvider = Provider<IgdbClient>(
  (ref) => IgdbClient(ref.watch(dioProvider)),
);
final igdbProvider = Provider<IgdbProvider>(
  (ref) => IgdbProvider(ref.watch(igdbClientProvider)),
);

final listenBrainzProvider = Provider<ListenBrainzService>(
  (ref) => ListenBrainzService(ref.watch(dioProvider)),
);
final lastFmServiceProvider = Provider<LastFmService>(
  (ref) => LastFmService(ref.watch(dioProvider)),
);

final categoryProvidersProvider =
    Provider.family<List<MediaProvider>, MediaCategory>((ref, category) {
      return switch (category) {
        MediaCategory.moviesAndSeries => [ref.watch(tmdbProvider)],
        MediaCategory.music => [
          ref.watch(itunesProvider),
          ref.watch(deezerProvider),
        ],
        MediaCategory.games => [ref.watch(igdbProvider)],
        MediaCategory.blankStudio => const [],
      };
    });

class ContentSearchService {
  ContentSearchService(this._ref);
  final Ref _ref;

  Future<SearchOutcome> search(
    MediaCategory category,
    String query, {
    MediaKind? kind,
  }) async {
    final clean = query.trim();
    if (clean.isEmpty) return const SearchOutcome(items: []);
    final providers = _ref.read(categoryProvidersProvider(category));
    final items = <MediaItem>[];
    final warnings = <String>[];
    final unconfigured = <String>[];

    await Future.wait(
      providers.map((provider) async {
        try {
          final result = await provider.search(clean, kind: kind);
          items.addAll(result);
        } on ProviderNotConfiguredException catch (error) {
          unconfigured.add(error.provider);
        } on MediaProviderException catch (error) {
          warnings.add('${provider.label}: ${error.message}');
        } catch (_) {
          warnings.add('${provider.label} returned an unexpected error.');
        }
      }),
    );

    final providerOrder = {
      for (var i = 0; i < providers.length; i++) providers[i].id: i,
    };
    items.sort(
      (a, b) => (providerOrder[a.provider] ?? 99).compareTo(
        providerOrder[b.provider] ?? 99,
      ),
    );
    final seen = <String>{};
    final unique = <MediaItem>[];
    for (final item in items) {
      final key =
          '${item.title.toLowerCase()}|${item.subtitle.toLowerCase()}|${item.kind.name}';
      if (seen.add(key)) unique.add(item);
    }
    return SearchOutcome(
      items: unique,
      warnings: warnings,
      notConfigured: unconfigured,
    );
  }
}

final contentSearchServiceProvider = Provider<ContentSearchService>(
  ContentSearchService.new,
);
