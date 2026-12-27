import '../../../core/models/media_item.dart';
import 'detected_link.dart';

DetectedLink? detectLink(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.contains(RegExp(r'\s'))) return null;

  var candidate = trimmed;
  if (!candidate.contains('://')) {
    if (!RegExp(r'^[\w-]+(\.[\w-]+)+(/.*)?$').hasMatch(candidate)) return null;
    candidate = 'https://$candidate';
  }
  final uri = Uri.tryParse(candidate);
  if (uri == null ||
      !(uri.scheme == 'http' || uri.scheme == 'https') ||
      uri.host.isEmpty) {
    return null;
  }

  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

  if (host == 'open.spotify.com' ||
      host == 'play.spotify.com' ||
      host.endsWith('.spotify.com')) {
    if (segments.length >= 2 && _spotifyTypes.contains(segments[0])) {
      final type = segments[0];
      final kind = (type == 'show' || type == 'episode')
          ? MediaKind.other
          : MediaKind.music;
      return DetectedLink(
        provider: LinkProvider.spotify,
        kind: kind,
        url: uri.toString(),
        resourceType: type,
        resourceId: segments[1],
      );
    }
    if (segments.isNotEmpty && _spotifyTypes.contains(segments.first)) {
      return DetectedLink(
        provider: LinkProvider.spotify,
        kind: MediaKind.music,
        url: uri.toString(),
        resourceType: segments.first,
      );
    }
    return DetectedLink(
      provider: LinkProvider.spotify,
      kind: MediaKind.music,
      url: uri.toString(),
    );
  }
  if (host == 'spoti.fi' && segments.isNotEmpty) {
    return DetectedLink(
      provider: LinkProvider.spotify,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: 'short',
      resourceId: segments.first,
    );
  }

  if (host == 'music.apple.com' || host == 'itunes.apple.com') {
    final typeIndex = segments.indexWhere(
      (s) => const {
        'album',
        'song',
        'playlist',
        'artist',
      }.contains(s.toLowerCase()),
    );
    final type = typeIndex >= 0 ? segments[typeIndex].toLowerCase() : 'song';
    final queryId = uri.queryParameters['i'];
    String id = queryId ?? '';
    if (id.isEmpty && typeIndex >= 0 && typeIndex + 1 < segments.length) {
      final last = segments.last;
      final match = RegExp(r'(\d{3,})').firstMatch(last);
      if (match != null) id = match.group(1)!;
    }
    return DetectedLink(
      provider: LinkProvider.appleMusic,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: queryId != null ? 'song' : type,
      resourceId: id,
    );
  }

  if (host == 'deezer.com' || host.endsWith('.deezer.com')) {
    final typeIndex = segments.indexWhere(
      (s) => const {
        'track',
        'album',
        'playlist',
        'artist',
      }.contains(s.toLowerCase()),
    );
    if (typeIndex >= 0 && typeIndex + 1 < segments.length) {
      return DetectedLink(
        provider: LinkProvider.deezer,
        kind: MediaKind.music,
        url: uri.toString(),
        resourceType: segments[typeIndex].toLowerCase(),
        resourceId: segments[typeIndex + 1],
      );
    }
    return DetectedLink(
      provider: LinkProvider.deezer,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: 'short',
    );
  }
  if (host == 'deezer.page.link' && segments.isNotEmpty) {
    return DetectedLink(
      provider: LinkProvider.deezer,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: 'short',
    );
  }

  if (host == 'music.youtube.com') {
    final videoId = uri.queryParameters['v'] ?? '';
    final playlistId = uri.queryParameters['list'] ?? '';
    if (videoId.isNotEmpty) {
      return DetectedLink(
        provider: LinkProvider.youtubeMusic,
        kind: MediaKind.music,
        url: uri.toString(),
        resourceType: 'video',
        resourceId: videoId,
      );
    }
    return DetectedLink(
      provider: LinkProvider.youtubeMusic,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: 'playlist',
      resourceId: playlistId,
    );
  }

  if (host == 'youtu.be' ||
      host == 'youtube.com' ||
      host == 'm.youtube.com' ||
      host.endsWith('.youtube.com')) {
    String videoId = uri.queryParameters['v'] ?? '';
    if (videoId.isEmpty && host == 'youtu.be' && segments.isNotEmpty) {
      videoId = segments.first;
    }
    if (videoId.isEmpty &&
        segments.length >= 2 &&
        (segments[0] == 'shorts' ||
            segments[0] == 'embed' ||
            segments[0] == 'live')) {
      videoId = segments[1];
    }
    final playlistId = uri.queryParameters['list'] ?? '';
    if (videoId.isNotEmpty) {
      return DetectedLink(
        provider: LinkProvider.youtube,
        kind: MediaKind.other,
        url: uri.toString(),
        resourceType: 'video',
        resourceId: videoId,
      );
    }
    return DetectedLink(
      provider: LinkProvider.youtube,
      kind: MediaKind.other,
      url: uri.toString(),
      resourceType: 'playlist',
      resourceId: playlistId,
    );
  }

  if (host == 'soundcloud.com' || host.endsWith('.soundcloud.com')) {
    return DetectedLink(
      provider: LinkProvider.soundcloud,
      kind: MediaKind.music,
      url: uri.toString(),
      resourceType: 'track',
      resourceId: segments.join('/'),
    );
  }

  if (host == 'themoviedb.org' || host.endsWith('.themoviedb.org')) {
    final typeIndex = segments.indexWhere((s) => s == 'movie' || s == 'tv');
    if (typeIndex >= 0 && typeIndex + 1 < segments.length) {
      final type = segments[typeIndex];
      final idMatch = RegExp(r'^(\d+)').firstMatch(segments[typeIndex + 1]);
      if (idMatch != null) {
        return DetectedLink(
          provider: LinkProvider.tmdb,
          kind: type == 'movie' ? MediaKind.movie : MediaKind.tvShow,
          url: uri.toString(),
          resourceType: type,
          resourceId: idMatch.group(1)!,
        );
      }
    }
    return DetectedLink(
      provider: LinkProvider.tmdb,
      kind: MediaKind.other,
      url: uri.toString(),
    );
  }

  if (host == 'igdb.com' || host.endsWith('.igdb.com')) {
    final index = segments.indexOf('games');
    if (index >= 0 && index + 1 < segments.length) {
      final slug = segments[index + 1].toLowerCase();
      return DetectedLink(
        provider: LinkProvider.igdb,
        kind: MediaKind.game,
        url: 'https://www.igdb.com/games/$slug',
        resourceType: 'game',
        resourceId: slug,
      );
    }
    return DetectedLink(
      provider: LinkProvider.igdb,
      kind: MediaKind.game,
      url: uri.toString(),
    );
  }

  return DetectedLink(
    provider: LinkProvider.unknown,
    kind: MediaKind.other,
    url: uri.toString(),
  );
}

const _spotifyTypes = {
  'track',
  'album',
  'playlist',
  'artist',
  'episode',
  'show',
};
