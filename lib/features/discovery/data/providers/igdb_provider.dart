import 'package:dio/dio.dart';

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';
import '../clients/igdb_client.dart';

class IgdbProvider implements MediaProvider {
  IgdbProvider(this._client);
  final IgdbClient _client;

  @override
  String get id => 'igdb';

  @override
  String get label => 'IGDB';

  @override
  bool get isConfigured => _client.isConfigured;

  @override
  String get configurationHint => 'IGDB_CLIENT_ID, IGDB_CLIENT_SECRET';

  @override
  Set<MediaCategory> get searchCategories => const {MediaCategory.games};

  @override
  Future<List<MediaItem>> search(String query, {MediaKind? kind}) async {
    if (!isConfigured) {
      throw const ProviderNotConfiguredException(
        provider: 'IGDB',
        requiredKeys: 'IGDB_CLIENT_ID and IGDB_CLIENT_SECRET',
      );
    }
    final escaped = query.replaceAll('"', r'\"');
    final apicalypse =
        'search "$escaped"; fields name, summary, rating, first_release_date, genres.name, platforms.name, cover.url; limit 20;';
    try {
      final games = await _client.queryGames(apicalypse);
      return games.map(_toItem).whereType<MediaItem>().toList();
    } on DioException {
      throw MediaProviderException(
        'IGDB could not be reached. Check your connection.',
        provider: id,
      );
    } on StateError {
      throw const ProviderNotConfiguredException(
        provider: 'IGDB',
        requiredKeys: 'IGDB_CLIENT_ID and IGDB_CLIENT_SECRET',
      );
    }
  }

  Future<MediaItem?> resolveUrl(String url) async {
    if (!isConfigured) {
      throw const ProviderNotConfiguredException(
        provider: 'IGDB',
        requiredKeys: 'IGDB_CLIENT_ID and IGDB_CLIENT_SECRET',
      );
    }
    final apicalypse =
        'fields name, summary, rating, first_release_date, genres.name, platforms.name, cover.url, url; where url = "$url"; limit 1;';
    try {
      final games = await _client.queryGames(apicalypse);
      if (games.isEmpty) return null;
      return _toItem(games.first);
    } on DioException {
      throw MediaProviderException('IGDB could not be reached.', provider: id);
    } on StateError {
      throw const ProviderNotConfiguredException(
        provider: 'IGDB',
        requiredKeys: 'IGDB_CLIENT_ID and IGDB_CLIENT_SECRET',
      );
    }
  }

  MediaItem? _toItem(Map<String, dynamic> map) {
    final name = map['name'] as String? ?? '';
    if (name.isEmpty) return null;
    final cover = Map<String, dynamic>.from(map['cover'] as Map? ?? const {});
    final rawUrl = cover['url'] as String?;
    String? artwork;
    if (rawUrl != null && rawUrl.isNotEmpty) {
      final withProtocol = rawUrl.startsWith('//') ? 'https:$rawUrl' : rawUrl;
      artwork = withProtocol.replaceFirst('t_thumb', 't_1080p');
    }
    final timestamp = (map['first_release_date'] as num?)?.toInt();
    final year = timestamp == null
        ? ''
        : DateTime.fromMillisecondsSinceEpoch(
            timestamp * 1000,
            isUtc: true,
          ).year.toString();
    final genres = ((map['genres'] as List?) ?? const [])
        .whereType<Map>()
        .map((g) => g['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .join(' · ');
    final platforms = ((map['platforms'] as List?) ?? const [])
        .whereType<Map>()
        .take(3)
        .map((p) => p['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .join(', ');
    final rating = (map['rating'] as num?)?.toDouble();
    final overviewParts = <String>[
      if (rating != null) 'Rating: ${(rating / 20).toStringAsFixed(1)} / 5',
      if (platforms.isNotEmpty) 'Platforms: $platforms',
      if ((map['summary'] as String?)?.isNotEmpty == true)
        map['summary'] as String,
    ];
    return MediaItem(
      id: 'igdb_${map['id']}',
      provider: id,
      kind: MediaKind.game,
      title: name,
      subtitle: year.isEmpty ? '' : '($year)',
      overview: overviewParts.join('\n'),
      artworkUrl: artwork,
      year: year,
      genres: genres,
      sourceUrl: map['url'] as String?,
      typeLabel: 'Game',
    );
  }
}
