import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/core/network/dio_provider.dart';
import 'package:showcard/core/services/haptics.dart';
import 'package:showcard/features/settings/application/settings_providers.dart';
import 'package:showcard/features/settings/data/memory_settings_repository.dart';
import 'package:showcard/features/settings/presentation/settings_screen.dart';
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

Dio _scrobbleDio({bool lastFmNotFound = false}) {
  final dio = Dio();
  dio.httpClientAdapter = _FakeAdapter((options) async {
    if (options.uri.path.contains('/listens')) {
      return ResponseBody.fromString(
        jsonEncode({
          'payload': {
            'listens': [
              {
                'listened_at': 100,
                'track_metadata': {
                  'track_name': 'The Painful Way',
                  'artist_name': 'Darren Korb',
                },
              },
            ],
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    if (lastFmNotFound) {
      return ResponseBody.fromString('not found', 404);
    }
    if (options.uri.host == 'lfm.xiffy.nl' ||
        options.uri.path.endsWith('/recenttracks.rss')) {
      return ResponseBody.fromString(
        '''<?xml version="1.0"?>
<rss version="2.0" xmlns:lfm="https://www.last.fm/api"><channel>
<item><title>Sigur Rós – Hoppípolla</title><lfm:artist>Sigur Rós</lfm:artist><lfm:track>Hoppípolla</lfm:track></item>
</channel></rss>''',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/rss+xml'],
        },
      );
    }
    return ResponseBody.fromString('not found', 404);
  });
  return dio;
}

void main() {
  tearDown(() => Haptics.enabled = true);

  test(
    'AppSettings persists usernames and ignores the legacy API key field',
    () {
      final parsed = AppSettings.fromJson({
        'hapticsEnabled': false,
        'lastFmApiKey': 'legacy-key',
        'lastFmUsername': '  rj  ',
        'listenBrainzUsername': ' rj ',
      });
      expect(parsed.hapticsEnabled, isFalse);
      expect(parsed.lastFmUsername, 'rj');
      expect(parsed.listenBrainzUsername, 'rj');

      final json = parsed.toJson();
      expect(json.containsKey('lastFmApiKey'), isFalse);
      expect(json['lastFmUsername'], 'rj');
      expect(json['listenBrainzUsername'], 'rj');

      final roundTrip = AppSettings.fromJson(json);
      expect(roundTrip.lastFmUsername, 'rj');
      expect(roundTrip.listenBrainzUsername, 'rj');
    },
  );

  testWidgets('settings shows friendly provider status and saves usernames', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = MemorySettingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          dioProvider.overrideWithValue(_scrobbleDio()),
        ],
        child: MaterialApp(
          theme: ShowcardTheme.dark(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('High quality export'), findsNothing);
    expect(find.text('Auto-save drafts'), findsNothing);
    expect(find.text('WEBP'), findsNothing);
    expect(find.text('MP4'), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(find.text('JPG'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Provider status'),
      220,
      scrollable: scrollable,
    );
    expect(find.text('TMDB_API_KEY'), findsNothing);
    expect(find.text('LASTFM_API_KEY'), findsNothing);
    expect(find.textContaining('.env'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('iTunes & Deezer'),
      180,
      scrollable: scrollable,
    );
    for (final label in const [
      'TMDB',
      'IGDB',
      'Spotify',
      'iTunes & Deezer',
      'ListenBrainz',
      'Last.fm',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }

    await tester.scrollUntilVisible(
      find.text('Music sources'),
      220,
      scrollable: scrollable,
    );
    final listenBrainzField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'ListenBrainz username',
    );
    await tester.scrollUntilVisible(
      listenBrainzField,
      180,
      scrollable: scrollable,
    );
    await tester.enterText(listenBrainzField, 'rj');
    await tester.tap(find.widgetWithText(FilledButton, 'Save').first);
    await tester.pumpAndSettle();

    expect((await repository.loadSettings()).listenBrainzUsername, 'rj');
    expect(find.text('ListenBrainz username saved.'), findsOneWidget);

    final lastFmField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Last.fm username',
    );
    await tester.scrollUntilVisible(lastFmField, 160, scrollable: scrollable);
    await tester.enterText(lastFmField, '@someuser');
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();
    expect((await repository.loadSettings()).lastFmUsername, 'someuser');
  });

  testWidgets('settings does not save or activate an unverified username', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = MemorySettingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          dioProvider.overrideWithValue(_scrobbleDio(lastFmNotFound: true)),
        ],
        child: MaterialApp(
          theme: ShowcardTheme.dark(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    final lastFmField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText == 'Last.fm username',
    );
    await tester.scrollUntilVisible(lastFmField, 220, scrollable: scrollable);
    final activeBefore = find.text('Active').evaluate().length;
    await tester.enterText(lastFmField, 'wrong-user');
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();

    expect((await repository.loadSettings()).lastFmUsername, isEmpty);
    expect(find.text('That Last.fm user was not found.'), findsOneWidget);
    expect(find.text('Active').evaluate().length, activeBefore);
  });

  testWidgets('haptics toggle updates the shared haptics state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = MemorySettingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: ShowcardTheme.dark(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    final hapticsSwitch = find.widgetWithText(SwitchListTile, 'Haptics');
    await tester.scrollUntilVisible(hapticsSwitch, 220, scrollable: scrollable);
    expect(Haptics.enabled, isTrue);
    await tester.tap(hapticsSwitch);
    await tester.pumpAndSettle();
    expect(Haptics.enabled, isFalse);
    expect((await repository.loadSettings()).hapticsEnabled, isFalse);

    await tester.tap(hapticsSwitch);
    await tester.pumpAndSettle();
    expect(Haptics.enabled, isTrue);
  });
}
