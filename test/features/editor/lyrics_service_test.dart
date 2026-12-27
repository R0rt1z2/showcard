import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/editor/data/lyrics_service.dart';
import 'package:showcard/features/editor/presentation/widgets/lyrics_picker_sheet.dart';
import 'package:showcard/shared/theme/showcard_theme.dart';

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

void main() {
  group('LyricsService', () {
    test('searches LRCLIB and skips instrumental or empty results', () async {
      late RequestOptions seen;
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter((options) async {
        seen = options;
        return ResponseBody.fromString(
          jsonEncode([
            {
              'trackName': 'Hoppípolla',
              'artistName': 'Sigur Rós',
              'albumName': 'TAKK...',
              'instrumental': true,
              'plainLyrics': null,
              'syncedLyrics': null,
            },
            {
              'trackName': 'Hoppípolla',
              'artistName': 'Sigur Rós',
              'albumName': 'Heima',
              'instrumental': false,
              'plainLyrics': 'Brosandi\nHendumst í hringi',
              'syncedLyrics': null,
            },
          ]),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final results = await LyricsService(dio)
          .search(trackName: 'Hoppípolla', artistName: 'Sigur Rós');
      expect(seen.uri.host, 'lrclib.net');
      expect(seen.uri.queryParameters['track_name'], 'Hoppípolla');
      expect(seen.uri.queryParameters['artist_name'], 'Sigur Rós');
      expect(results, hasLength(1));
      expect(results.single.albumName, 'Heima');
      expect(results.single.lyrics, 'Brosandi\nHendumst í hringi');
      expect(results.single.sections, hasLength(1));
    });

    test('falls back to synced lyrics when plain lyrics are absent', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode([
            {
              'trackName': 'Test Song',
              'artistName': 'Tester',
              'albumName': '',
              'plainLyrics': null,
              'syncedLyrics': '[00:12.34] First line\n[00:15.00] Second line',
            },
          ]),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final results = await LyricsService(dio).search(trackName: 'Test Song');
      expect(results.single.lyrics, 'First line\nSecond line');
    });

    test(
      'reports a friendly error when the lyrics service is unreachable',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _FakeAdapter((options) async {
          return ResponseBody.fromString('down', 503);
        });
        await expectLater(
          LyricsService(dio).search(trackName: 'Test'),
          throwsA(
            isA<LyricsException>().having(
              (error) => error.message,
              'message',
              contains('could not be reached'),
            ),
          ),
        );
      },
    );

    test('splits tagged lyrics into labelled sections', () {
      const lyrics = '''
[Verse 1]
First line
Second line

[Chorus]
Chorus line one
Chorus line two
''';
      final sections = LyricsService.sectionsFrom(lyrics);
      expect(sections.map((s) => s.label), ['Verse 1', 'Chorus']);
      expect(sections.first.lines, ['First line', 'Second line']);
      expect(sections.last.text, 'Chorus line one\nChorus line two');
    });

    test('splits a long untagged block into selectable parts', () {
      final lyrics = List.generate(9, (i) => 'Line ${i + 1}').join('\n');
      final sections = LyricsService.sectionsFrom(lyrics);
      expect(sections.map((s) => s.label), ['Part 1', 'Part 2', 'Part 3']);
      expect(sections.last.lines, ['Line 9']);
    });

    test('parses LRC timestamps, metadata and multiple tags per line', () {
      const lrc = '''
[ar:Example Artist]
[ti:Example Song]
[00:12.5][01:03.00] Chorus line
[00:05.250] First line
[00:12.500] Chorus line
''';
      final lines = LyricsService.parseTimedLines(lrc);
      expect(lines.map((line) => line.text).toList(), [
        'First line',
        'Chorus line',
        'Chorus line',
        'Chorus line',
      ]);
      expect(lines.map((line) => line.time.inMilliseconds).toList(), [
        5250,
        12500,
        12500,
        63000,
      ]);
    });

    test(
      'keeps synced lyrics from search and maps sections to timestamps',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _FakeAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode([
              {
                'trackName': 'Synced Song',
                'artistName': 'Tester',
                'albumName': 'Album',
                'plainLyrics':
                    '[Verse]\nFirst line\nSecond line\n\n[Chorus]\nChorus line',
                'syncedLyrics': '[00:10.00] First line\n[00:13.00] Second line\n[00:20.00] Chorus line',
              },
            ]),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        final result = await LyricsService(dio)
            .search(trackName: 'Synced Song');
        expect(result.single.hasTiming, isTrue);
        expect(result.single.timedLines, hasLength(3));
        final sections = result.single.sections;
        expect(sections, hasLength(2));
        expect(sections.first.hasTiming, isTrue);
        expect(sections.first.timedLines.map((line) => line.text).toList(), [
          'First line',
          'Second line',
        ]);
        expect(
          sections.last.timedLines.single.time,
          const Duration(seconds: 20),
        );
      },
    );

    test('aligns timed lyrics to the preview start and tracks position', () {
      final lines = [
        const TimedLyricLine(time: Duration(seconds: 12), text: 'One'),
        const TimedLyricLine(time: Duration(seconds: 15), text: 'Two'),
        const TimedLyricLine(time: Duration(seconds: 18), text: 'Three'),
      ];
      final aligned = LyricsService.alignToPreviewStart(lines);
      expect(aligned.map((line) => line.time.inSeconds).toList(), [0, 3, 6]);
      expect(LyricsService.timedLineIndexAt(aligned, Duration.zero), 0);
      expect(
        LyricsService.timedLineIndexAt(aligned, const Duration(seconds: 2)),
        0,
      );
      expect(
        LyricsService.timedLineIndexAt(aligned, const Duration(seconds: 3)),
        1,
      );
      expect(
        LyricsService.timedLineIndexAt(aligned, const Duration(seconds: 9)),
        2,
      );
      expect(
        LyricsService.timedLineIndexAt(
          aligned,
          const Duration(milliseconds: -100),
        ),
        -1,
      );
    });

    test(
      'round-trips timed lyrics through LRC encoding for saved projects',
      () {
        const lines = [
          TimedLyricLine(time: Duration(milliseconds: 0), text: 'One'),
          TimedLyricLine(time: Duration(milliseconds: 2500), text: 'Two'),
          TimedLyricLine(time: Duration(minutes: 1, seconds: 5), text: 'Three'),
        ];
        final encoded = LyricsService.encodeTimedLines(lines);
        expect(encoded.split('\n'), hasLength(3));
        final decoded = LyricsService.decodeTimedLines(encoded);
        expect(decoded, hasLength(3));
        expect(decoded.map((line) => line.text).toList(), [
          'One',
          'Two',
          'Three',
        ]);
        expect(decoded.map((line) => line.time.inMilliseconds).toList(), [
          0,
          2500,
          65000,
        ]);
        expect(LyricsService.decodeTimedLines(''), isEmpty);
        expect(LyricsService.decodeTimedLines('not lrc or json'), isEmpty);
      },
    );
  });

  testWidgets(
    'lyrics picker shows matches, sections and pops the chosen section',
    (tester) async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode([
            {
              'trackName': 'Hoppípolla',
              'artistName': 'Sigur Rós',
              'albumName': 'Heima',
              'plainLyrics': '[Verse 1]\nBrosandi\nHendumst í hringi\n\n[Chorus]\nHöldumst í hendur',
            },
          ]),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      String? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: ShowcardTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    picked = await showModalBottomSheet<String>(
                      context: context,
                      builder: (_) => LyricsPickerSheet(
                        service: LyricsService(dio),
                        trackName: 'Hoppípolla',
                        artistName: 'Sigur Rós',
                      ),
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Hoppípolla'), findsWidgets);
      expect(find.textContaining('Heima'), findsOneWidget);
      await tester.tap(find.text('Hoppípolla').last);
      await tester.pumpAndSettle();

      expect(find.text('Choose a section'), findsOneWidget);
      expect(find.text('Verse 1'), findsOneWidget);
      expect(find.text('Chorus'), findsOneWidget);
      await tester.tap(find.text('Chorus'));
      await tester.pumpAndSettle();

      expect(picked, 'Höldumst í hendur');
    },
  );

  testWidgets('lyrics picker forwards timestamps for a synced section', (
    tester,
  ) async {
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode([
          {
            'trackName': 'Synced Song',
            'artistName': 'Tester',
            'albumName': 'Album',
            'plainLyrics': '[Verse]\nFirst line\n\n[Chorus]\nChorus line',
            'syncedLyrics': '[00:05.00] First line\n[00:11.50] Chorus line',
          },
        ]),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    String? picked;
    List<TimedLyricLine>? timed;
    await tester.pumpWidget(
      MaterialApp(
        theme: ShowcardTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  picked = await showModalBottomSheet<String>(
                    context: context,
                    builder: (_) => LyricsPickerSheet(
                      service: LyricsService(dio),
                      trackName: 'Synced Song',
                      artistName: 'Tester',
                      onTimedSelection: (lines) => timed = lines,
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Synced'), findsOneWidget);
    await tester.tap(find.text('Synced Song'));
    await tester.pumpAndSettle();

    expect(find.text('Synced'), findsWidgets);
    await tester.tap(find.text('Chorus'));
    await tester.pumpAndSettle();

    expect(picked, 'Chorus line');
    expect(timed, hasLength(1));
    expect(timed!.single.text, 'Chorus line');
    expect(timed!.single.time, const Duration(milliseconds: 11500));
  });
}
