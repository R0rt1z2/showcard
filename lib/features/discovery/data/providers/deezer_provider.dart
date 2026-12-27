import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';

class DeezerProvider implements MediaProvider {
  DeezerProvider(this._dio);
  final Dio _dio;

  @override
  String get id => 'deezer';

  @override
  String get label => 'Deezer';

  @override
  bool get isConfigured => true;

  @override
  String get configurationHint => 'No key needed';

  @override
  Set<MediaCategory> get searchCategories => const {MediaCategory.music};

  @override
  Future<List<MediaItem>> search(String query, {MediaKind? kind}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.deezer.com/search',
        queryParameters: {'q': query, 'limit': 25},
      );
      final data = (response.data?['data'] as List?) ?? const [];
      final items = <MediaItem>[];
      for (final raw in data.whereType<Map>()) {
        final map = Map<String, dynamic>.from(raw);
        final title = map['title'] as String? ?? '';
        if (title.isEmpty) continue;
        final artist = Map<String, dynamic>.from(
          map['artist'] as Map? ?? const {},
        );
        final album = Map<String, dynamic>.from(
          map['album'] as Map? ?? const {},
        );
        items.add(
          MediaItem(
            id: 'deezer_${map['id']}',
            provider: id,
            kind: MediaKind.music,
            title: title,
            subtitle: artist['name'] as String? ?? '',
            overview: album['title'] as String? ?? '',
            artworkUrl:
                album['cover_xl'] as String? ?? album['cover_big'] as String?,
            genres: '',
            sourceUrl: map['link'] as String?,
            previewUrl: map['preview'] as String?,
            typeLabel: 'Song',
          ),
        );
      }
      return items;
    } on DioException {
      throw MediaProviderException(
        kIsWeb
            ? 'This source blocks browser requests, so it is skipped in the web preview. It works in the Android app.'
            : 'Deezer could not be reached. Check your connection.',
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
    try {
      final results = await search(
        [cleanTitle, if (artist.trim().isNotEmpty) artist.trim()].join(' '),
      );
      final wantedTitle = cleanTitle.toLowerCase();
      final wantedArtist = artist.trim().toLowerCase();
      MediaItem? sameTitle;
      for (final item in results) {
        final preview = item.previewUrl?.trim() ?? '';
        if (preview.isEmpty) continue;
        final titleMatches = item.title.trim().toLowerCase() == wantedTitle;
        final artistMatches =
            wantedArtist.isEmpty ||
            item.subtitle.trim().toLowerCase() == wantedArtist;
        if (titleMatches && artistMatches) return preview;
        if (titleMatches) sameTitle ??= item;
      }
      return sameTitle?.previewUrl;
    } catch (_) {
      return null;
    }
  }

  Future<MediaItem?> resolveUrl(String resolvedUrl) async {
    final uri = Uri.tryParse(resolvedUrl);
    if (uri == null) return null;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;
    final type = segments.first;
    if (segments.length < 2 ||
        !const {'track', 'album', 'playlist'}.contains(type)) {
      return null;
    }
    final idValue = segments[1];
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.deezer.com/$type/$idValue',
      );
      final map = response.data ?? const {};
      if (map['error'] != null) return null;
      final title = map['title'] as String? ?? '';
      if (title.isEmpty) return null;
      final artist = Map<String, dynamic>.from(
        map['artist'] as Map? ?? const {},
      );
      final creator = Map<String, dynamic>.from(
        map['creator'] as Map? ?? const {},
      );
      final cover =
          (map['cover_xl'] as String?) ?? (map['picture_xl'] as String?);
      final release = map['release_date'] as String? ?? '';
      final kindLabel = switch (type) {
        'album' => 'Album',
        'playlist' => 'Playlist',
        _ => 'Song',
      };
      return MediaItem(
        id: 'deezer_$type$idValue',
        provider: id,
        kind: MediaKind.music,
        title: title,
        subtitle: (artist['name'] ?? creator['name'] ?? '') as String,
        overview: (map['description'] as String?) ?? '',
        artworkUrl: cover,
        year: release.length >= 4 ? release.substring(0, 4) : '',
        genres: '',
        sourceUrl: map['link'] as String? ?? resolvedUrl,
        previewUrl: map['preview'] as String?,
        typeLabel: kindLabel,
      );
    } on DioException {
      throw MediaProviderException(
        'Deezer could not be reached.',
        provider: id,
      );
    }
  }
}
