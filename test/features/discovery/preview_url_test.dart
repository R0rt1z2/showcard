import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/discovery/data/providers/deezer_provider.dart';
import 'package:showcard/features/discovery/data/providers/itunes_provider.dart';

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

Dio _dioWith(Map<String, dynamic> body) {
  final dio = Dio();
  dio.httpClientAdapter = _FakeAdapter((options) async {
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  });
  return dio;
}

void main() {
  test('iTunes search maps previewUrl into MediaItem', () async {
    final dio = _dioWith({
      'results': [
        {
          'trackId': 42,
          'trackName': 'Blue Monday',
          'artistName': 'New Order',
          'collectionName': 'Power, Corruption & Lies',
          'artworkUrl100': 'https://art.example/100x100bb.jpg',
          'previewUrl': 'https://audio.example/blue-monday.m4a',
          'trackViewUrl': 'https://music.apple.com/song/42',
          'primaryGenreName': 'Pop',
        },
      ],
    });
    final items = await ItunesProvider(dio).search('Blue Monday');
    expect(items, hasLength(1));
    expect(items.single.previewUrl, 'https://audio.example/blue-monday.m4a');
  });

  test('findPreviewUrl resolves a track that arrived without a clip', () async {
    late RequestOptions seen;
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter((options) async {
      seen = options;
      return ResponseBody.fromString(
        jsonEncode({
          'results': [
            {
              'trackId': 7,
              'trackName': 'Blue Monday',
              'artistName': 'New Order',
              'previewUrl': 'https://audio.example/clip.m4a',
            },
          ],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final url = await ItunesProvider(dio)
        .findPreviewUrl(title: 'Blue Monday', artist: 'New Order');
    expect(seen.uri.queryParameters['term'], 'Blue Monday New Order');
    expect(url, 'https://audio.example/clip.m4a');
  });

  test('Deezer search maps the preview field into MediaItem', () async {
    final dio = _dioWith({
      'data': [
        {
          'id': 99,
          'title': 'Blue Monday',
          'artist': {'name': 'New Order'},
          'album': {
            'title': 'Power, Corruption & Lies',
            'cover_xl': 'https://art.example/cover.jpg',
          },
          'link': 'https://www.deezer.com/track/99',
          'preview': 'https://cdns.example/preview.mp3',
        },
      ],
    });
    final items = await DeezerProvider(dio).search('Blue Monday');
    expect(items, hasLength(1));
    expect(items.single.previewUrl, 'https://cdns.example/preview.mp3');
    expect(
      items.single.copyWith(title: 'Renamed').previewUrl,
      'https://cdns.example/preview.mp3',
    );
  });

  test(
    'Deezer resolves a fresh MP3 preview for an edited track identity',
    () async {
      final dio = _dioWith({
        'data': [
          {
            'id': 100,
            'title': 'I Got You',
            'artist': {'name': 'Bebe Rexha'},
            'preview': 'https://cdns.example/fresh-preview.mp3',
          },
        ],
      });
      final url = await DeezerProvider(dio)
          .findPreviewUrl(title: 'I Got You', artist: 'Bebe Rexha');
      expect(url, 'https://cdns.example/fresh-preview.mp3');
    },
  );
}
