import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';

class TmdbProvider implements MediaProvider {
  TmdbProvider(this._dio, {String? apiKey})
    : _apiKey = apiKey ?? AppConfig.tmdbApiKey;
  final Dio _dio;
  final String _apiKey;

  static const imageBase = 'https://image.tmdb.org/t/p/w500';

  @override
  String get id => 'tmdb';

  @override
  String get label => 'TMDB';

  @override
  bool get isConfigured => _apiKey.isNotEmpty;

  @override
  String get configurationHint => 'TMDB_API_KEY';

  @override
  Set<MediaCategory> get searchCategories => const {
    MediaCategory.moviesAndSeries,
  };

  @override
  Future<List<MediaItem>> search(String query, {MediaKind? kind}) async {
    if (!isConfigured) {
      throw const ProviderNotConfiguredException(
        provider: 'TMDB',
        requiredKeys: 'TMDB_API_KEY',
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.themoviedb.org/3/search/multi',
        queryParameters: {
          'api_key': _apiKey,
          'query': query,
          'include_adult': false,
        },
      );
      final results = (response.data?['results'] as List?) ?? const [];
      final items = <MediaItem>[];
      for (final raw in results.whereType<Map>()) {
        final map = Map<String, dynamic>.from(raw);
        final mediaType = map['media_type'] as String?;
        final itemKind = switch (mediaType) {
          'movie' => MediaKind.movie,
          'tv' => MediaKind.tvShow,
          _ => null,
        };
        if (itemKind == null) continue;
        if (kind != null && kind != itemKind) continue;
        final title =
            (map['title'] as String?) ?? (map['name'] as String?) ?? '';
        if (title.isEmpty) continue;
        final poster = map['poster_path'] as String?;
        final date =
            (map['release_date'] as String?) ??
            (map['first_air_date'] as String?) ??
            '';
        items.add(
          MediaItem(
            id: 'tmdb_${itemKind.name}_${map['id']}',
            provider: id,
            kind: itemKind,
            title: title,
            subtitle: itemKind == MediaKind.movie ? 'Movie' : 'TV Series',
            overview: map['overview'] as String? ?? '',
            artworkUrl: poster == null ? null : '$imageBase$poster',
            year: date.length >= 4 ? date.substring(0, 4) : '',
            genres: '',
            typeLabel: itemKind == MediaKind.movie ? 'Movie' : 'Series',
          ),
        );
      }
      return items;
    } on DioException {
      throw MediaProviderException(
        'TMDB could not be reached. Check your connection.',
        provider: id,
      );
    }
  }

  Future<MediaItem> fetchById(MediaKind kind, String tmdbId) async {
    if (!isConfigured) {
      throw const ProviderNotConfiguredException(
        provider: 'TMDB',
        requiredKeys: 'TMDB_API_KEY',
      );
    }
    final path = kind == MediaKind.movie ? 'movie' : 'tv';
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.themoviedb.org/3/$path/$tmdbId',
        queryParameters: {'api_key': _apiKey},
      );
      final map = response.data ?? const {};
      final title = (map['title'] as String?) ?? (map['name'] as String?) ?? '';
      if (title.isEmpty) {
        throw MediaProviderException(
          'TMDB has no details for this link.',
          provider: id,
        );
      }
      final poster = map['poster_path'] as String?;
      final date =
          (map['release_date'] as String?) ??
          (map['first_air_date'] as String?) ??
          '';
      final genres = ((map['genres'] as List?) ?? const [])
          .whereType<Map>()
          .map((g) => g['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .join(' · ');
      return MediaItem(
        id: 'tmdb_${kind.name}_$tmdbId',
        provider: id,
        kind: kind,
        title: title,
        subtitle: kind == MediaKind.movie ? 'Movie' : 'TV Series',
        overview: map['overview'] as String? ?? '',
        artworkUrl: poster == null ? null : '$imageBase$poster',
        year: date.length >= 4 ? date.substring(0, 4) : '',
        genres: genres,
        sourceUrl: 'https://www.themoviedb.org/$path/$tmdbId',
        typeLabel: kind == MediaKind.movie ? 'Movie' : 'Series',
      );
    } on DioException {
      throw MediaProviderException(
        'TMDB could not be reached. Check your connection.',
        provider: id,
      );
    }
  }
}
