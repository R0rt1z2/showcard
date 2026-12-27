import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';

class ItunesProvider implements MediaProvider {
  ItunesProvider(this._dio);
  final Dio _dio;

  @override
  String get id => 'itunes';

  @override
  String get label => 'iTunes / Apple Music';

  @override
  bool get isConfigured => true;

  @override
  String get configurationHint => 'No key needed';

  @override
  Set<MediaCategory> get searchCategories => const {MediaCategory.music};

  static String upgradeArtwork(String? url) {
    if (url == null || url.isEmpty) return '';
    return url.replaceAll('100x100bb', '900x900bb');
  }

  Future<Map<String, dynamic>> _getJson(
    String path,
    Map<String, dynamic> queryParameters,
  ) async {
    final response = await _dio.get<String>(
      path,
      queryParameters: queryParameters,
      options: Options(responseType: ResponseType.plain),
    );
    final raw = response.data;
    if (raw == null || raw.trim().isEmpty) return const {};
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic>
        ? decoded
        : Map<String, dynamic>.from(decoded as Map);
  }

  @override
  Future<List<MediaItem>> search(String query, {MediaKind? kind}) async {
    try {
      final data = await _getJson('https://itunes.apple.com/search', {
        'term': query,
        'media': 'music',
        'entity': 'song',
        'limit': 25,
      });
      final results = (data['results'] as List?) ?? const [];
      final items = <MediaItem>[];
      for (final raw in results.whereType<Map>()) {
        final map = Map<String, dynamic>.from(raw);
        final title =
            (map['trackName'] as String?) ??
            (map['collectionName'] as String?) ??
            '';
        if (title.isEmpty) continue;
        final artwork = upgradeArtwork(map['artworkUrl100'] as String?);
        final release = map['releaseDate'] as String? ?? '';
        items.add(
          MediaItem(
            id: 'itunes_${map['trackId'] ?? map['collectionId'] ?? title.hashCode}',
            provider: id,
            kind: MediaKind.music,
            title: title,
            subtitle: map['artistName'] as String? ?? '',
            overview: map['collectionName'] as String? ?? '',
            artworkUrl: artwork.isEmpty ? null : artwork,
            year: release.length >= 4 ? release.substring(0, 4) : '',
            genres: map['primaryGenreName'] as String? ?? '',
            sourceUrl: map['trackViewUrl'] as String?,
            previewUrl: map['previewUrl'] as String?,
            typeLabel: 'Song',
          ),
        );
      }
      return items;
    } catch (_) {
      throw MediaProviderException(
        'iTunes could not be reached. Check your connection.',
        provider: id,
      );
    }
  }

  Future<String?> findPreviewUrl({
    required String title,
    String artist = '',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return null;
    final query = [
      cleanTitle,
      if (artist.trim().isNotEmpty) artist.trim(),
    ].join(' ');
    try {
      final results = await search(query);
      final wantedTitle = cleanTitle.toLowerCase();
      final wantedArtist = artist.trim().toLowerCase();
      MediaItem? match;
      for (final item in results) {
        final url = item.previewUrl?.trim() ?? '';
        if (url.isEmpty) continue;
        final sameTitle = item.title.trim().toLowerCase() == wantedTitle;
        final sameArtist =
            wantedArtist.isEmpty ||
            item.subtitle.trim().toLowerCase() == wantedArtist;
        if (sameTitle && sameArtist) return url;
        if (sameTitle && match == null) match = item;
        if (sameTitle && artist.trim().isEmpty) return url;
      }
      return match?.previewUrl;
    } catch (_) {
      return null;
    }
  }

  Future<String?> findArtworkUrl({
    required String title,
    String artist = '',
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) return null;
    try {
      final items = await search(
        [cleanTitle, if (artist.trim().isNotEmpty) artist.trim()].join(' '),
      );
      final wantedTitle = cleanTitle.toLowerCase();
      final wantedArtist = artist.trim().toLowerCase();
      MediaItem? sameTitle;
      for (final item in items) {
        final artwork = item.artworkUrl?.trim() ?? '';
        if (artwork.isEmpty) continue;
        final titleMatches = item.title.trim().toLowerCase() == wantedTitle;
        final artistMatches =
            wantedArtist.isEmpty ||
            item.subtitle.trim().toLowerCase() == wantedArtist;
        if (titleMatches && artistMatches) return artwork;
        if (titleMatches) sameTitle ??= item;
      }
      return sameTitle?.artworkUrl;
    } catch (_) {
      return null;
    }
  }

  Future<MediaItem?> lookup(String id) async {
    try {
      final data = await _getJson('https://itunes.apple.com/lookup', {
        'id': id,
        'entity': 'song',
      });
      final results = (data['results'] as List?) ?? const [];
      if (results.isEmpty) return null;
      final map = Map<String, dynamic>.from(results.first as Map);
      final title =
          (map['trackName'] as String?) ??
          (map['collectionName'] as String?) ??
          '';
      if (title.isEmpty) return null;
      final artwork = upgradeArtwork(map['artworkUrl100'] as String?);
      final release = map['releaseDate'] as String? ?? '';
      return MediaItem(
        id: 'itunes_${map['trackId'] ?? map['collectionId'] ?? id}',
        provider: id,
        kind: MediaKind.music,
        title: title,
        subtitle: map['artistName'] as String? ?? '',
        overview: map['collectionName'] as String? ?? '',
        artworkUrl: artwork.isEmpty ? null : artwork,
        year: release.length >= 4 ? release.substring(0, 4) : '',
        genres: map['primaryGenreName'] as String? ?? '',
        sourceUrl: map['trackViewUrl'] as String?,
        previewUrl: map['previewUrl'] as String?,
        typeLabel: 'Song',
      );
    } catch (_) {
      throw MediaProviderException(
        'Apple Music could not be reached.',
        provider: id,
      );
    }
  }
}
