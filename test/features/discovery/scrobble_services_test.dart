import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/discovery/data/providers/lastfm_service.dart';
import 'package:showcard/features/discovery/data/providers/listenbrainz_service.dart';
import 'package:showcard/features/discovery/domain/media_provider.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

Dio _dioWith(Future<ResponseBody> Function(RequestOptions options) handler) {
  final dio = Dio();
  dio.httpClientAdapter = _FakeAdapter(handler);
  return dio;
}

const _rss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/">
<channel>
<title>rj recent tracks</title>
<item>
<title>Sigur Rós – Hoppípolla</title>
<link>https://www.last.fm/music/Sigur+R%C3%B3s/_/Hopp%C3%ADpolla</link>
<description><![CDATA[<p>Sigur Rós – Hoppípolla</p>]]></description>
<media:content url="https://img.example/cover.jpg" medium="image"/>
</item>
<item>
<title>Boards of Canada - Roygbiv &amp; More</title>
<link>https://www.last.fm/music/Boards+of+Canada/_/Roygbiv</link>
<description>Ambient classic</description>
</item>
<item>
<title>Sigur Rós – Hoppípolla</title>
</item>
<item>
<title>Single &lt;Title&gt;</title>
<description>Standalone track</description>
</item>
</channel>
</rss>''';

void main() {
  group('LastFmService', () {
    test('parses recent tracks from public profile RSS without a key', () {
      final items = LastFmService.parseRecentRss(_rss, 'rj');
      expect(items, hasLength(3));

      expect(items[0].title, 'Hoppípolla');
      expect(items[0].subtitle, 'Sigur Rós');
      expect(items[0].overview, isEmpty);
      expect(items[0].artworkUrl, 'https://img.example/cover.jpg');
      expect(items[0].provider, 'lastfm');
      expect(items[0].kind.name, 'music');

      expect(items[1].title, 'Roygbiv & More');
      expect(items[1].subtitle, 'Boards of Canada');
      expect(items[1].overview, 'Ambient classic');
      expect(items[1].artworkUrl, isNull);

      expect(items[2].title, 'Single <Title>');
      expect(items[2].subtitle, isEmpty);
      expect(items[2].overview, 'Standalone track');
    });

    test('honours the requested count', () {
      expect(LastFmService.parseRecentRss(_rss, 'rj', count: 2), hasLength(2));
    });

    test('parses the community Last.fm feed fields including album art', () {
      const feed = '''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:lfm="https://www.last.fm/api">
<channel>
<item>
  <title>David Landau - A Peanut Sat On a Railroad Track</title>
  <link>https://www.last.fm/music/David+Landau/_/A+Peanut+Sat+On+a+Railroad+Track</link>
  <description><![CDATA[<a href="https://www.last.fm/music/David+Landau"> David Landau</a>]]></description>
  <enclosure url="https://lastfm-img.freetls.fastly.net/i/u/174s/cover.jpg" type="image/png"/>
  <lfm:artist>David Landau</lfm:artist>
  <lfm:track>A Peanut Sat On a Railroad Track</lfm:track>
  <lfm:album>Rocket to the Moon</lfm:album>
</item>
</channel>
</rss>''';
      final items = LastFmService.parseRecentRss(feed, '@rj');
      expect(items, hasLength(1));
      expect(items.single.title, 'A Peanut Sat On a Railroad Track');
      expect(items.single.subtitle, 'David Landau');
      expect(items.single.overview, 'Rocket to the Moon');
      expect(
        items.single.artworkUrl,
        'https://lastfm-img.freetls.fastly.net/i/u/174s/cover.jpg',
      );
      expect(items.single.sourceUrl, contains('/music/David+Landau/'));
    });

    test('fetches the keyless Last.fm bridge with no API key', () async {
      late RequestOptions seen;
      final dio = _dioWith((options) async {
        seen = options;
        return ResponseBody.fromString(
          _rss,
          200,
          headers: {
            Headers.contentTypeHeader: ['application/rss+xml; charset=utf-8'],
          },
        );
      });

      final items = await LastFmService(dio).recentTracks('@rj', count: 4);
      expect(items, hasLength(3));
      expect(seen.uri.host, 'lfm.xiffy.nl');
      expect(seen.uri.path, '/rj');
      expect(seen.uri.queryParameters.containsKey('api_key'), isFalse);
      expect(seen.responseType, ResponseType.plain);
      expect(seen.headers['User-Agent'], contains('Mozilla/5.0'));
    });

    test(
      'falls back to the Last.fm RSS endpoint when the bridge is down',
      () async {
        var requests = 0;
        final dio = _dioWith((options) async {
          requests++;
          if (requests == 1) {
            return ResponseBody.fromString('unavailable', 503);
          }
          expect(options.uri.host, 'www.last.fm');
          expect(options.uri.path, '/user/rj/recenttracks.rss');
          return ResponseBody.fromString(
            _rss,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/rss+xml'],
            },
          );
        });

        final items = await LastFmService(dio).recentTracks('rj');
        expect(items, hasLength(3));
        expect(requests, 2);
      },
    );

    test('reports a friendly error when Last.fm blocks the profile', () async {
      final dio = _dioWith(
        (options) async => ResponseBody.fromString(
          '<html><title>DataDome Client Challenge</title></html>',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        ),
      );

      await expectLater(
        LastFmService(dio).recentTracks('rj'),
        throwsA(
          isA<MediaProviderException>().having(
            (error) => error.message,
            'message',
            contains('ListenBrainz'),
          ),
        ),
      );
    });

    test('maps 404 to a not-found message', () async {
      final dio = _dioWith(
        (options) async => ResponseBody.fromString('not found', 404),
      );

      await expectLater(
        LastFmService(dio).recentTracks('missing-user'),
        throwsA(
          isA<MediaProviderException>().having(
            (error) => error.message,
            'message',
            'That Last.fm user was not found.',
          ),
        ),
      );
    });
  });

  group('ListenBrainzService', () {
    test(
      'returns multiple recent listens with cover art and deduplication',
      () async {
        late RequestOptions seen;
        final payload = {
          'payload': {
            'count': 4,
            'listens': [
              {
                'listened_at': 100,
                'recording_msid': 'msid-1',
                'track_metadata': {
                  'track_name': 'The Painful Way',
                  'artist_name': 'Darren Korb',
                  'release_name': 'Hades: Original Soundtrack',
                  'mbid_mapping': {
                    'recording_mbid': 'rec-1',
                    'caa_id': 27353933082,
                    'caa_release_mbid': 'bdc5ba64-e80d-41c0-ba48-8f8785c2d7e8',
                  },
                },
              },
              {
                'listened_at': 99,
                'recording_msid': 'msid-1b',
                'track_metadata': {
                  'track_name': 'The Painful Way',
                  'artist_name': 'Darren Korb',
                },
              },
              {
                'listened_at': 98,
                'recording_msid': 'msid-2',
                'track_metadata': {
                  'track_name': 'Ocarina Medley',
                  'artist_name': 'Koji Kondo',
                  'release_name': 'Hyrule Symphony',
                },
              },
            ],
          },
        };
        final dio = _dioWith((options) async {
          seen = options;
          return ResponseBody.fromString(
            jsonEncode(payload),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final items = await ListenBrainzService(dio)
            .recentListens('rj', count: 5);
        expect(items, hasLength(2));
        expect(seen.uri.path, '/1/user/rj/listens');
        expect(seen.uri.queryParameters['count'], '5');

        expect(items[0].title, 'The Painful Way');
        expect(items[0].subtitle, 'Darren Korb');
        expect(items[0].overview, 'Hades: Original Soundtrack');
        expect(
          items[0].artworkUrl,
          'https://coverartarchive.org/release/bdc5ba64-e80d-41c0-ba48-8f8785c2d7e8/27353933082-500.jpg',
        );
        expect(items[0].sourceUrl, 'https://listenbrainz.org/user/rj/');

        expect(items[1].title, 'Ocarina Medley');
        expect(items[1].subtitle, 'Koji Kondo');
        expect(items[1].overview, 'Hyrule Symphony');
      },
    );

    test('maps an unknown user to a friendly message', () async {
      final dio = _dioWith(
        (options) async => ResponseBody.fromString('not found', 404),
      );

      await expectLater(
        ListenBrainzService(dio).recentListens('missing-user'),
        throwsA(
          isA<MediaProviderException>().having(
            (error) => error.message,
            'message',
            'That ListenBrainz user was not found.',
          ),
        ),
      );
    });

    test('rejects an empty username before making a request', () async {
      var requested = false;
      final dio = _dioWith((options) async {
        requested = true;
        return ResponseBody.fromString('{}', 200);
      });

      await expectLater(
        ListenBrainzService(dio).recentListens('  '),
        throwsA(isA<MediaProviderException>()),
      );
      expect(requested, isFalse);
    });
  });
}
