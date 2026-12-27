import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/media_item.dart';
import 'package:showcard/features/import/domain/detected_link.dart';
import 'package:showcard/features/import/domain/link_detector.dart';

void main() {
  group('detectLink', () {
    test('returns null for plain text', () {
      expect(detectLink('just some words'), isNull);
      expect(detectLink('   '), isNull);
    });

    test('detects Spotify track', () {
      final link = detectLink(
        'https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT?si=abc',
      )!;
      expect(link.provider, LinkProvider.spotify);
      expect(link.kind, MediaKind.music);
      expect(link.resourceType, 'track');
      expect(link.resourceId, '4cOdK2wGLETKBW3PvgPWqT');
    });

    test('detects Apple Music song with i query parameter', () {
      final link = detectLink(
        'https://music.apple.com/us/album/song-name/123456789?i=987654321',
      )!;
      expect(link.provider, LinkProvider.appleMusic);
      expect(link.resourceType, 'song');
      expect(link.resourceId, '987654321');
    });

    test('detects Deezer track', () {
      final link = detectLink('https://www.deezer.com/en/track/3135556')!;
      expect(link.provider, LinkProvider.deezer);
      expect(link.resourceType, 'track');
      expect(link.resourceId, '3135556');
    });

    test('detects YouTube video and rejects playlists', () {
      final video = detectLink('https://youtu.be/dQw4w9WgXcQ')!;
      expect(video.provider, LinkProvider.youtube);
      expect(video.resourceType, 'video');
      expect(video.resourceId, 'dQw4w9WgXcQ');

      final playlist = detectLink(
        'https://www.youtube.com/playlist?list=PL123',
      )!;
      expect(playlist.provider, LinkProvider.youtube);
      expect(playlist.resourceType, 'playlist');
    });

    test('detects YouTube Music video', () {
      final link = detectLink('https://music.youtube.com/watch?v=abc123XYZ')!;
      expect(link.provider, LinkProvider.youtubeMusic);
      expect(link.kind, MediaKind.music);
      expect(link.resourceId, 'abc123XYZ');
    });

    test('detects SoundCloud', () {
      final link = detectLink('soundcloud.com/artist/track-name')!;
      expect(link.provider, LinkProvider.soundcloud);
      expect(link.kind, MediaKind.music);
      expect(link.resourceType, 'track');
    });

    test('detects TMDB movie and TV', () {
      final movie = detectLink(
        'https://www.themoviedb.org/movie/603-the-matrix',
      )!;
      expect(movie.provider, LinkProvider.tmdb);
      expect(movie.kind, MediaKind.movie);
      expect(movie.resourceId, '603');

      final tv = detectLink('https://www.themoviedb.org/tv/1396-breaking-bad')!;
      expect(tv.kind, MediaKind.tvShow);
      expect(tv.resourceId, '1396');
    });

    test('detects IGDB game slug', () {
      final link = detectLink('https://www.igdb.com/games/elden-ring')!;
      expect(link.provider, LinkProvider.igdb);
      expect(link.kind, MediaKind.game);
      expect(link.resourceId, 'elden-ring');
    });

    test('falls back to web link for other hosts', () {
      final link = detectLink('https://example.com/page')!;
      expect(link.provider, LinkProvider.unknown);
      expect(link.kind, MediaKind.other);
    });
  });
}
