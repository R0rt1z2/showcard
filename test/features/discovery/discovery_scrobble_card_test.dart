import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/core/network/dio_provider.dart';
import 'package:showcard/features/discovery/presentation/discovery_search_screen.dart';
import 'package:showcard/features/settings/application/settings_providers.dart';
import 'package:showcard/features/settings/data/memory_settings_repository.dart';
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
  testWidgets('music discovery loads recent ListenBrainz and Last.fm tracks', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const rss = '''<?xml version="1.0"?>
<rss version="2.0"><channel>
<item><title>Sigur Rós – Hoppípolla</title></item>
</channel></rss>''';
    final listenBrainzJson = jsonEncode({
      'payload': {
        'count': 1,
        'listens': [
          {
            'listened_at': 100,
            'recording_msid': 'msid-1',
            'track_metadata': {
              'track_name': 'The Painful Way',
              'artist_name': 'Darren Korb',
              'release_name': 'Hades: Original Soundtrack',
            },
          },
        ],
      },
    });
    final dio = Dio();
    dio.httpClientAdapter = _FakeAdapter((options) async {
      if (options.uri.path.contains('/listens')) {
        return ResponseBody.fromString(
          listenBrainzJson,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      if (options.uri.host == 'lfm.xiffy.nl' ||
          options.uri.path.endsWith('/recenttracks.rss')) {
        return ResponseBody.fromString(
          rss,
          200,
          headers: {
            Headers.contentTypeHeader: ['application/rss+xml'],
          },
        );
      }
      return ResponseBody.fromString('unexpected', 500);
    });

    final repository = MemorySettingsRepository(
      settings: AppSettings.defaults.copyWith(
        listenBrainzUsername: 'rj',
        lastFmUsername: 'rj',
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repository),
          dioProvider.overrideWithValue(dio),
        ],
        child: MaterialApp(
          theme: ShowcardTheme.dark(),
          home: const DiscoverySearchScreen(slug: 'music'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Fetch'));
    await tester.pumpAndSettle();

    expect(find.text('The Painful Way'), findsOneWidget);
    expect(find.text('Hoppípolla'), findsNothing);
    expect((await repository.loadSettings()).listenBrainzUsername, 'rj');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Last.fm'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Fetch'));
    await tester.pumpAndSettle();

    expect(find.text('Hoppípolla'), findsOneWidget);
    expect(find.text('Sigur Rós'), findsOneWidget);
    expect(find.text('The Painful Way'), findsNothing);
    expect((await repository.loadSettings()).lastFmUsername, 'rj');
  });
}
