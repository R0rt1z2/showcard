import 'package:dio/dio.dart';

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';
import '../clients/spotify_client.dart';

class SpotifyProvider implements MediaProvider {
  SpotifyProvider(this._client);
  final SpotifyClient _client;

  @override
  String get id => 'spotify';

  @override
  String get label => 'Spotify';

  @override
  bool get isConfigured => _client.isConfigured;

  @override
  String get configurationHint => 'SPOTIFY_CLIENT_ID, SPOTIFY_CLIENT_SECRET';

  @override
  Set<MediaCategory> get searchCategories => const {MediaCategory.music};

  @override
  Future<List<MediaItem>> search(String query, {MediaKind? kind}) async {
    if (!isConfigured) {
      throw const ProviderNotConfiguredException(
        provider: 'Spotify',
        requiredKeys: 'SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET',
      );
    }
    try {
      final response = await _client.get<Map<String, dynamic>>(
        'https://api.spotify.com/v1/search',
        query: {'q': query, 'type': 'track', 'limit': 20},
      );
      final tracks =
          ((response.data?['tracks'] as Map?)?['items'] as List?) ?? const [];
      final items = <MediaItem>[];
      for (final raw in tracks.whereType<Map>()) {
        final map = Map<String, dynamic>.from(raw);
        final title = map['name'] as String? ?? '';
        if (title.isEmpty) continue;
        final artists = ((map['artists'] as List?) ?? const [])
            .whereType<Map>()
            .map((a) => a['name']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .join(', ');
        final album = Map<String, dynamic>.from(
          map['album'] as Map? ?? const {},
        );
        final images = (album['images'] as List?) ?? const [];
        final artwork = images.whereType<Map>().isEmpty
            ? null
            : images.first['url'] as String?;
        final release = album['release_date'] as String? ?? '';
        items.add(
          MediaItem(
            id: 'spotify_${map['id']}',
            provider: id,
            kind: MediaKind.music,
            title: title,
            subtitle: artists,
            overview: album['name'] as String? ?? '',
            artworkUrl: artwork,
            year: release.length >= 4 ? release.substring(0, 4) : '',
            genres: '',
            sourceUrl: (map['external_urls'] as Map?)?['spotify'] as String?,
            typeLabel: 'Song',
          ),
        );
      }
      return items;
    } on DioException {
      throw MediaProviderException(
        'Spotify could not be reached. Check your connection.',
        provider: id,
      );
    } on StateError {
      throw const ProviderNotConfiguredException(
        provider: 'Spotify',
        requiredKeys: 'SPOTIFY_CLIENT_ID and SPOTIFY_CLIENT_SECRET',
      );
    }
  }

  Future<MediaItem?> resolveUrl(
    String url,
    String type,
    String spotifyId,
  ) async {
    if (!isConfigured) return null;
    if (!const {'track', 'album'}.contains(type)) return null;
    try {
      final response = await _client.get<Map<String, dynamic>>(
        'https://api.spotify.com/v1/$type/${type}s/$spotifyId',
      );
      final map = response.data ?? const {};
      final title = map['name'] as String? ?? '';
      if (title.isEmpty) return null;
      final artists = ((map['artists'] as List?) ?? const [])
          .whereType<Map>()
          .map((a) => a['name']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .join(', ');
      final images = (map['images'] as List?) ?? const [];
      final artwork = images.whereType<Map>().isEmpty
          ? null
          : images.first['url'] as String?;
      final release = map['release_date'] as String? ?? '';
      return MediaItem(
        id: 'spotify_${type}_$spotifyId',
        provider: id,
        kind: MediaKind.music,
        title: title,
        subtitle: artists,
        overview: type == 'album'
            ? 'Album'
            : (map['album'] as Map?)?['name'] as String? ?? '',
        artworkUrl: artwork,
        year: release.length >= 4 ? release.substring(0, 4) : '',
        genres: '',
        sourceUrl: url,
        typeLabel: type == 'album' ? 'Album' : 'Song',
      );
    } on DioException {
      return null;
    } on StateError {
      return null;
    }
  }
}
