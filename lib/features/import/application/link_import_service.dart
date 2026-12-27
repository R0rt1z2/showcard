import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/media_item.dart';
import '../../../core/network/dio_provider.dart';
import '../../discovery/application/content_providers.dart';
import '../../discovery/data/providers/deezer_provider.dart';
import '../../discovery/data/providers/igdb_provider.dart';
import '../../discovery/data/providers/itunes_provider.dart';
import '../../discovery/data/providers/spotify_provider.dart';
import '../../discovery/data/providers/tmdb_provider.dart';
import '../../discovery/domain/media_provider.dart';
import '../domain/detected_link.dart';
import '../domain/link_detector.dart';

class LinkImportException implements Exception {
  const LinkImportException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LinkImportService {
  LinkImportService({
    required this.dio,
    required this.tmdb,
    required this.itunes,
    required this.deezer,
    required this.spotify,
    required this.igdb,
  });

  final Dio dio;
  final TmdbProvider tmdb;
  final ItunesProvider itunes;
  final DeezerProvider deezer;
  final SpotifyProvider spotify;
  final IgdbProvider igdb;

  DetectedLink? detect(String input) => detectLink(input);

  Future<MediaItem> resolve(String input) async {
    final detected = detect(input);
    if (detected == null) {
      throw const LinkImportException(
        'Paste a valid link from Spotify, Apple Music, Deezer, YouTube, SoundCloud, TMDB or IGDB.',
      );
    }
    return resolveLink(detected);
  }

  Future<MediaItem> resolveLink(DetectedLink link) async {
    try {
      return await switch (link.provider) {
        LinkProvider.spotify => _resolveSpotify(link),
        LinkProvider.appleMusic => _resolveAppleMusic(link),
        LinkProvider.deezer => _resolveDeezer(link),
        LinkProvider.youtubeMusic => _resolveYouTube(link, music: true),
        LinkProvider.youtube => _resolveYouTube(link, music: false),
        LinkProvider.soundcloud => _resolveSoundCloud(link),
        LinkProvider.tmdb => _resolveTmdb(link),
        LinkProvider.igdb => _resolveIgdb(link),
        LinkProvider.unknown => _resolveOpenGraph(link),
      };
    } on LinkImportException {
      rethrow;
    } on ProviderNotConfiguredException catch (error) {
      throw LinkImportException(
        '${error.provider} needs ${error.requiredKeys}. Add it with --dart-define to import this link.',
      );
    } on MediaProviderException catch (error) {
      throw LinkImportException(error.message);
    } on DioException {
      throw const LinkImportException(
        'The link could not be reached. Check your connection and try again.',
      );
    }
  }

  Future<MediaItem> _resolveSpotify(DetectedLink link) async {
    var url = link.url;
    var type = link.resourceType;
    var id = link.resourceId;
    if (type == 'short') {
      final resolved = await _followRedirect(url);
      if (resolved == null) {
        throw const LinkImportException(
          'Spotify short link could not be resolved.',
        );
      }
      final parsed = detectLink(resolved);
      if (parsed == null || parsed.provider != LinkProvider.spotify) {
        throw const LinkImportException(
          'Spotify short link did not point to a Spotify item.',
        );
      }
      url = parsed.url;
      type = parsed.resourceType;
      id = parsed.resourceId;
    }
    if (spotify.isConfigured &&
        id.isNotEmpty &&
        (type == 'track' || type == 'album')) {
      final item = await spotify.resolveUrl(url, type, id);
      if (item != null) return item;
    }
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'https://open.spotify.com/oembed',
        queryParameters: {'url': url},
      );
      final map = response.data ?? const {};
      final title = map['title'] as String? ?? '';
      if (title.isNotEmpty) {
        return MediaItem(
          id: 'spotify_${id.isEmpty ? title.hashCode : id}',
          provider: 'spotify',
          kind: link.kind,
          title: title,
          subtitle: 'Spotify',
          artworkUrl: map['thumbnail_url'] as String?,
          overview: type == 'playlist' ? 'Playlist' : '',
          sourceUrl: url,
          typeLabel: switch (type) {
            'album' => 'Album',
            'playlist' => 'Playlist',
            'artist' => 'Artist',
            _ => 'Song',
          },
        );
      }
    } on DioException {
      // Fall through to the import error.
    }
    throw const LinkImportException(
      'Spotify metadata was not available for this link.',
    );
  }

  Future<MediaItem> _resolveAppleMusic(DetectedLink link) async {
    if (link.resourceId.isEmpty) {
      throw const LinkImportException('This Apple Music link has no item id.');
    }
    final item = await itunes.lookup(link.resourceId);
    if (item == null) {
      throw const LinkImportException(
        'Apple Music did not return metadata for this link.',
      );
    }
    return item.copyWith(sourceUrl: link.url);
  }

  Future<MediaItem> _resolveDeezer(DetectedLink link) async {
    var url = link.url;
    if (link.resourceType == 'short') {
      final resolved = await _followRedirect(url);
      if (resolved == null) {
        throw const LinkImportException(
          'Deezer short link could not be resolved.',
        );
      }
      url = resolved;
    }
    final item = await deezer.resolveUrl(url);
    if (item == null) {
      throw const LinkImportException(
        'This Deezer link is not a track, album or playlist Showcard can read.',
      );
    }
    return item;
  }

  Future<MediaItem> _resolveYouTube(
    DetectedLink link, {
    required bool music,
  }) async {
    if (link.resourceType != 'video' || link.resourceId.isEmpty) {
      throw const LinkImportException(
        'YouTube playlists and channels are not supported yet. Use a single video link.',
      );
    }
    final watchUrl = music
        ? 'https://music.youtube.com/watch?v=${link.resourceId}'
        : 'https://www.youtube.com/watch?v=${link.resourceId}';
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'https://www.youtube.com/oembed',
        queryParameters: {'url': watchUrl, 'format': 'json'},
      );
      final map = response.data ?? const {};
      final title = map['title'] as String? ?? '';
      if (title.isNotEmpty) {
        return MediaItem(
          id: 'youtube_${link.resourceId}',
          provider: music ? 'youtube_music' : 'youtube',
          kind: music ? MediaKind.music : MediaKind.other,
          title: title,
          subtitle: map['author_name'] as String? ?? '',
          artworkUrl: map['thumbnail_url'] as String?,
          sourceUrl: watchUrl,
          typeLabel: music ? 'Song' : 'Video',
        );
      }
    } on DioException {
      // Fall through to Open Graph.
    }
    final fallback = await _resolveOpenGraph(
      DetectedLink(
        provider: LinkProvider.unknown,
        kind: music ? MediaKind.music : MediaKind.other,
        url: watchUrl,
        resourceType: 'video',
      ),
    );
    return fallback.copyWith(
      id: 'youtube_${link.resourceId}',
      provider: music ? 'youtube_music' : 'youtube',
      subtitle: music ? fallback.subtitle : 'YouTube',
      typeLabel: music ? 'Song' : 'Video',
    );
  }

  Future<MediaItem> _resolveSoundCloud(DetectedLink link) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'https://soundcloud.com/oembed',
        queryParameters: {'url': link.url, 'format': 'json'},
      );
      final map = response.data ?? const {};
      final title = map['title'] as String? ?? '';
      if (title.isEmpty) {
        throw const LinkImportException(
          'SoundCloud returned no metadata for this link.',
        );
      }
      return MediaItem(
        id: 'soundcloud_${link.resourceId.isEmpty ? title.hashCode : link.resourceId}',
        provider: 'soundcloud',
        kind: MediaKind.music,
        title: title,
        subtitle: map['author_name'] as String? ?? '',
        artworkUrl: map['thumbnail_url'] as String?,
        overview: map['description'] as String? ?? '',
        sourceUrl: link.url,
        typeLabel: 'Track',
      );
    } on DioException {
      throw const LinkImportException(
        'SoundCloud metadata was not available for this link.',
      );
    }
  }

  Future<MediaItem> _resolveTmdb(DetectedLink link) async {
    if (link.resourceId.isEmpty ||
        (link.kind != MediaKind.movie && link.kind != MediaKind.tvShow)) {
      throw const LinkImportException('Use a TMDB movie or TV show link.');
    }
    return tmdb.fetchById(link.kind, link.resourceId);
  }

  Future<MediaItem> _resolveIgdb(DetectedLink link) async {
    if (link.resourceId.isEmpty) {
      throw const LinkImportException('Use an IGDB game page link.');
    }
    final item = await igdb.resolveUrl(link.url);
    if (item == null) {
      throw const LinkImportException('IGDB has no game for this link yet.');
    }
    return item;
  }

  Future<MediaItem> _resolveOpenGraph(DetectedLink link) async {
    try {
      final response = await dio.get<String>(
        link.url,
        options: Options(
          responseType: ResponseType.plain,
          headers: const {'Accept': 'text/html'},
        ),
      );
      final html = response.data ?? '';
      final meta = parseOpenGraph(html);
      final title = meta['title'] ?? '';
      if (title.isEmpty) {
        throw const LinkImportException(
          'This link does not expose a title or artwork Showcard can read.',
        );
      }
      return MediaItem(
        id: 'web_${link.url.hashCode}',
        provider: 'web',
        kind: link.kind,
        title: title,
        subtitle: meta['site'] ?? Uri.tryParse(link.url)?.host ?? '',
        overview: meta['description'] ?? '',
        artworkUrl: meta['image'],
        sourceUrl: link.url,
        typeLabel: link.kind == MediaKind.music ? 'Track' : 'Link',
      );
    } on LinkImportException {
      rethrow;
    } on DioException {
      throw const LinkImportException(
        'This source is not supported yet, and the page could not be read.',
      );
    }
  }

  Future<String?> _followRedirect(String url) async {
    var current = url;
    for (var i = 0; i < 4; i++) {
      try {
        final response = await dio.get<String>(
          current,
          options: Options(
            followRedirects: false,
            validateStatus: (status) => status != null && status < 400,
            responseType: ResponseType.plain,
          ),
        );
        final location = response.headers.value('location');
        if (location == null || location.isEmpty) return current;
        current = Uri.parse(current).resolve(location).toString();
      } on DioException catch (error) {
        final location = error.response?.headers.value('location');
        if (location != null && location.isNotEmpty) {
          current = Uri.parse(current).resolve(location).toString();
          continue;
        }
        return null;
      }
    }
    return current;
  }
}

Map<String, String?> parseOpenGraph(String html) {
  final result = <String, String?>{};
  final metaTags = RegExp(
    r'<meta\b[^>]*>',
    caseSensitive: false,
  ).allMatches(html);
  for (final tag in metaTags) {
    final text = tag.group(0)!;
    final keyMatch = RegExp(
      r'''(?:property|name)\s*=\s*["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(text);
    final contentMatch = RegExp(
      r'''content\s*=\s*["']([^"']*)["']''',
      caseSensitive: false,
    ).firstMatch(text);
    if (keyMatch == null || contentMatch == null) continue;
    final key = keyMatch.group(1)!.toLowerCase();
    final content = _decodeEntities(contentMatch.group(1)!);
    if (content.isEmpty) continue;
    if (key == 'og:title' || key == 'twitter:title') {
      result.putIfAbsent('title', () => content);
    }
    if (key == 'og:image' || key == 'twitter:image') {
      result.putIfAbsent('image', () => content);
    }
    if (key == 'og:description' || key == 'description') {
      result.putIfAbsent('description', () => content);
    }
    if (key == 'og:site_name') result.putIfAbsent('site', () => content);
  }
  if (result['title'] == null) {
    final titleTag = RegExp(
      r'<title[^>]*>([^<]+)</title>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    if (titleTag != null) {
      result['title'] = _decodeEntities(titleTag.group(1)!.trim());
    }
  }
  return result;
}

String _decodeEntities(String input) {
  return input
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&#x2F;', '/')
      .replaceAll('&#47;', '/');
}

final linkImportServiceProvider = Provider<LinkImportService>((ref) {
  return LinkImportService(
    dio: ref.watch(dioProvider),
    tmdb: ref.watch(tmdbProvider),
    itunes: ref.watch(itunesProvider),
    deezer: ref.watch(deezerProvider),
    spotify: ref.watch(spotifyProvider),
    igdb: ref.watch(igdbProvider),
  );
});

Future<MediaItem> importFromLink(LinkImportService service, String url) =>
    service.resolve(url);
