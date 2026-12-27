import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';

class LastFmService {
  LastFmService(this._dio);
  final Dio _dio;

  static const _browserUserAgent =
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36';

  static String normalizeUsername(String raw) =>
      raw.trim().replaceFirst(RegExp(r'^@+'), '');

  Future<List<MediaItem>> recentTracks(
    String username, {
    int count = 12,
  }) async {
    final clean = normalizeUsername(username);
    if (clean.isEmpty) {
      throw const MediaProviderException(
        'Enter a Last.fm username.',
        provider: 'lastfm',
      );
    }

    DioException? networkError;
    var sawNotFound = false;
    final encoded = Uri.encodeComponent(clean);
    final bridgeUrl = 'https://lfm.xiffy.nl/$encoded';
    final endpoints = <String>[
      if (kIsWeb)
        'https://api.allorigins.win/raw?url=${Uri.encodeQueryComponent(bridgeUrl)}'
      else
        bridgeUrl,
      'https://www.last.fm/user/$encoded/recenttracks.rss',
    ];

    for (final endpoint in endpoints) {
      try {
        final response = await _dio.get<String>(
          endpoint,
          options: Options(
            responseType: ResponseType.plain,
            validateStatus: (status) => status != null && status < 500,
            headers: {
              'Accept': 'application/rss+xml, application/xml;q=0.9, text/xml;q=0.8, */*;q=0.5',
              if (!kIsWeb) 'User-Agent': _browserUserAgent,
            },
          ),
        );
        final status = response.statusCode ?? 200;
        if (status == 404) {
          sawNotFound = true;
          continue;
        }
        if (status == 403 || status == 406 || status == 429) continue;

        final body = response.data ?? '';
        final lower = body.toLowerCase();
        if (lower.contains('datadome') ||
            lower.contains('client challenge') ||
            lower.contains('captcha')) {
          continue;
        }
        if (lower.contains('<rss') ||
            lower.contains('<channel') ||
            lower.contains('<item')) {
          final items = parseRecentRss(body, clean, count: count);
          if (items.isNotEmpty) return items;
          if (lower.contains('<channel')) return const [];
        }
      } on DioException catch (error) {
        networkError = error;
      }
    }

    if (sawNotFound || networkError?.response?.statusCode == 404) {
      throw const MediaProviderException(
        'That Last.fm user was not found.',
        provider: 'lastfm',
      );
    }
    throw const MediaProviderException(
      'Last.fm could not be reached right now. Try again in a moment, or load your listens from ListenBrainz.',
      provider: 'lastfm',
    );
  }

  static List<MediaItem> parseRecentRss(
    String xml,
    String username, {
    int count = 12,
  }) {
    final clean = normalizeUsername(username);
    final items = <MediaItem>[];
    final seen = <String>{};
    final itemPattern = RegExp(
      r'<item(?:\s[^>]*)?>([\s\S]*?)</item>',
      caseSensitive: false,
    );
    for (final match in itemPattern.allMatches(xml)) {
      if (items.length >= count) break;
      final block = match.group(1) ?? '';
      final titleRaw = _tag(block, 'title') ?? '';
      var artist = _tag(block, 'lfm:artist') ?? _tag(block, 'artist') ?? '';
      var track =
          _tag(block, 'lfm:track') ??
          _tag(block, 'track') ??
          _tag(block, 'song') ??
          '';
      final album = _tag(block, 'lfm:album') ?? '';
      if (track.isEmpty) {
        final separator = RegExp(r'\s+[–—]\s+').hasMatch(titleRaw)
            ? RegExp(r'\s+[–—]\s+')
            : RegExp(r'\s+-\s+');
        final parts = titleRaw.split(separator);
        if (parts.length >= 2) {
          if (artist.isEmpty) artist = parts.first.trim();
          track = parts.sublist(1).join(' - ').trim();
        } else {
          track = titleRaw.trim();
        }
      }
      if (track.isEmpty) continue;
      final key = '${track.toLowerCase()}|${artist.toLowerCase()}';
      if (!seen.add(key)) continue;

      final description = _tag(block, 'description') ?? '';
      final rawTitle = titleRaw.trim();
      final normalized = '$artist – $track';
      final overview = album.isNotEmpty
          ? album
          : description.isEmpty ||
                description == rawTitle ||
                description == normalized ||
                description == '$artist - $track' ||
                description == artist
          ? ''
          : description;
      final link = _tag(block, 'link');
      final artwork = _artwork(block);
      items.add(
        MediaItem(
          id: 'lastfm_${clean}_${track.hashCode.abs()}_${artist.hashCode.abs()}',
          provider: 'lastfm',
          kind: MediaKind.music,
          title: track,
          subtitle: artist,
          overview: overview,
          artworkUrl: artwork,
          sourceUrl: link == null || link.isEmpty
              ? 'https://www.last.fm/user/${Uri.encodeComponent(clean)}/'
              : link,
          typeLabel: 'Song',
        ),
      );
    }
    return items;
  }

  static String? _tag(String block, String name) {
    final match = RegExp(
      '<$name(?:\\s[^>]*)?>([\\s\\S]*?)</$name>',
      caseSensitive: false,
    ).firstMatch(block);
    if (match == null) return null;
    return _decodeXml(match.group(1) ?? '');
  }

  static String? _artwork(String block) {
    final patterns = <RegExp>[
      RegExp(
        r'''<media:content[^>]+url=["']([^"']+)["']''',
        caseSensitive: false,
      ),
      RegExp(r'''<enclosure[^>]+url=["']([^"']+)["']''', caseSensitive: false),
      RegExp(
        r'''<itunes:image[^>]+href=["']([^"']+)["']''',
        caseSensitive: false,
      ),
      RegExp(r'<image>\s*<url>([\s\S]*?)</url>', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(block);
      if (match == null) continue;
      final value = _decodeXml(match.group(1) ?? '');
      if (value.isNotEmpty) return value;
    }
    return null;
  }

  static String _decodeXml(String input) {
    var text = input.trim();
    final cdata = RegExp(r'^<!\[CDATA\[([\s\S]*?)\]\]>$').firstMatch(text);
    if (cdata != null) text = cdata.group(1) ?? '';
    text = text.replaceAll(RegExp(r'<[^>]+>'), ' ');
    text = text
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'");
    text = text.replaceAllMapped(RegExp(r'&#(x?[0-9A-Fa-f]+);'), (match) {
      final raw = match.group(1) ?? '';
      final isHex = raw.startsWith('x') || raw.startsWith('X');
      final code = isHex
          ? int.tryParse(raw.substring(1), radix: 16)
          : int.tryParse(raw);
      return code == null ? match.group(0)! : String.fromCharCode(code);
    });
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
