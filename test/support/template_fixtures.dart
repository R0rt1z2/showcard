import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/core/models/media_item.dart';
import 'package:showcard/core/models/timed_lyric.dart';
import 'package:showcard/features/templates/domain/template_definition.dart';
import 'package:showcard/features/templates/presentation/template_preview.dart';

MediaItem longMediaFor(TemplateDefinition template) {
  return switch (template.family) {
    TemplateFamily.music => const MediaItem(
      id: 'fixture-music',
      provider: 'fixture',
      kind: MediaKind.music,
      title: 'The Slow Rush (Deluxe Collector Edition)',
      subtitle: 'Tame Impala · Album · 2020',
      overview: 'A sprawling, sun-bleached fourth album that drifts between disco, psychedelia and wistful synth pop, stretching every groove to its limit.',
      year: '2020',
      genres: 'Psychedelic Pop · Disco · Synthpop',
      typeLabel: 'Album',
    ),
    TemplateFamily.movies => const MediaItem(
      id: 'fixture-movie',
      provider: 'fixture',
      kind: MediaKind.movie,
      title: 'The Grand Budapest Hotel: Criterion Collector Edition',
      subtitle: 'Director · 2014 · 1h 39m',
      overview: 'A legendary concierge and his trusted lobby boy get tangled in the theft of a priceless painting and the battle for an enormous family fortune.',
      year: '2014',
      genres: 'Comedy · Adventure · Crime',
      typeLabel: 'Movie',
    ),
    TemplateFamily.games => const MediaItem(
      id: 'fixture-game',
      provider: 'fixture',
      kind: MediaKind.game,
      title: 'Elden Ring: Shadow of the Erdtree Ultimate Edition',
      subtitle: 'FromSoftware · 2024 · Action RPG',
      overview: 'An expansive open-world action role-playing game set in the Lands Between, where players explore a vast realm of myth and danger.',
      year: '2024',
      genres: 'Action RPG · Open World · Dark Fantasy',
      typeLabel: 'Game',
    ),
    TemplateFamily.universal => const MediaItem(
      id: 'fixture-universal',
      provider: 'fixture',
      kind: MediaKind.other,
      title: 'A Very Long Title That Should Wrap Gracefully In Any Card Layout',
      subtitle: 'A subtitle that keeps going for a while to test every layout',
      overview: 'A long descriptive paragraph that tests how text blocks behave when there is barely enough room for them in a compact preview tile.',
      year: '2026',
      genres: 'Editorial · Minimal · Featured',
      typeLabel: 'Media',
    ),
  };
}

Future<void> pumpTemplate(
  WidgetTester tester,
  TemplateDefinition template, {
  MediaItem? media,
  CardDesign design = const CardDesign(),
  String? title,
  String? subtitle,
  double width = 260,
  double? height,
  List<String>? lines,
  List<double> audioBands = const [],
  bool audioLive = false,
  bool audioUnavailable = false,
  bool audioPlaying = false,
  Duration audioPosition = Duration.zero,
  double audioProgress = 0,
  List<TimedLyricLine> timedLyrics = const [],
  List<TimedLyricLine> liveTimedLyrics = const [],
  bool exportQuality = false,
  double? vinylTurns,
}) async {
  final aspect = design.aspectRatio ?? template.aspectRatio;
  final h = height ?? width / aspect;
  tester.view.physicalSize = const Size(1200, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(1200, 1400)),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            height: h,
            child: TemplatePreview(
              template: template,
              media: media,
              design: design,
              title: title,
              subtitle: subtitle,
              lines: lines,
              radius: 0,
              audioBands: audioBands,
              audioLive: audioLive,
              audioUnavailable: audioUnavailable,
              audioPlaying: audioPlaying,
              audioPosition: audioPosition,
              audioProgress: audioProgress,
              timedLyrics: timedLyrics,
              liveTimedLyrics: liveTimedLyrics,
              exportQuality: exportQuality,
              vinylTurns: vinylTurns,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

void expectTemplateClean(WidgetTester tester, String label) {
  final error = tester.takeException();
  expect(
    error,
    isNull,
    reason: 'Template overflow or render error in $label: $error',
  );
}
