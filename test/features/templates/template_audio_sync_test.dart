import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/core/models/timed_lyric.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';

import '../../support/template_fixtures.dart';

void main() {
  testWidgets('audio visualizer labels live, idle and unavailable states', (
    tester,
  ) async {
    final template = TemplateCatalog.byId('audio-visualizer');
    final media = longMediaFor(template);

    await pumpTemplate(
      tester,
      template,
      media: media,
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.text('PLAY PREVIEW FOR SPECTRUM'), findsOneWidget);
    expectTemplateClean(tester, 'visualizer idle');

    await pumpTemplate(
      tester,
      template,
      media: media,
      audioUnavailable: true,
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.text('PREVIEW AUDIO UNAVAILABLE'), findsOneWidget);
    expectTemplateClean(tester, 'visualizer unavailable');

    await pumpTemplate(
      tester,
      template,
      media: media,
      audioBands: List<double>.generate(16, (i) => i / 15),
      audioLive: true,
      audioPlaying: true,
      audioProgress: 0.4,
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.text('LIVE SPECTRUM'), findsOneWidget);
    expect(find.text('PLAY PREVIEW FOR SPECTRUM'), findsNothing);
    expectTemplateClean(tester, 'visualizer live');
  });

  testWidgets('music player transport reflects playback state and progress', (
    tester,
  ) async {
    final template = TemplateCatalog.byId('music-player');
    final media = longMediaFor(template);

    await pumpTemplate(
      tester,
      template,
      media: media,
      audioPlaying: true,
      audioProgress: 0.8,
      audioPosition: const Duration(seconds: 24),
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    final fills = tester
        .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .where((box) => box.widthFactor != null)
        .toList();
    expect(fills.any((box) => (box.widthFactor! - 0.8).abs() < 0.001), isTrue);
    expectTemplateClean(tester, 'player playing');

    await pumpTemplate(
      tester,
      template,
      media: media,
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expectTemplateClean(tester, 'player idle');
  });

  testWidgets('synced lyrics highlight the active timed line', (tester) async {
    final template = TemplateCatalog.byId('lyrics-card');
    final media = longMediaFor(template);
    const timed = [
      TimedLyricLine(time: Duration.zero, text: 'First line'),
      TimedLyricLine(time: Duration(seconds: 2), text: 'Second line'),
      TimedLyricLine(time: Duration(seconds: 4), text: 'Third line'),
    ];
    const design = CardDesign(lyrics: 'First line\nSecond line\nThird line');

    await pumpTemplate(
      tester,
      template,
      media: media,
      design: design,
      timedLyrics: timed,
      audioPosition: Duration.zero,
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(find.text('SYNCED LYRICS'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('First line')).style?.fontWeight,
      FontWeight.w800,
    );
    expect(
      tester.widget<Text>(find.text('Second line')).style?.fontWeight,
      FontWeight.w500,
    );
    expectTemplateClean(tester, 'lyrics first line');

    await pumpTemplate(
      tester,
      template,
      media: media,
      design: design,
      timedLyrics: timed,
      audioPosition: const Duration(seconds: 2, milliseconds: 400),
      width: 300,
      height: 300 / template.aspectRatio,
    );
    expect(
      tester.widget<Text>(find.text('First line')).style?.fontWeight,
      FontWeight.w500,
    );
    expect(
      tester.widget<Text>(find.text('Second line')).style?.fontWeight,
      FontWeight.w800,
    );
    expectTemplateClean(tester, 'lyrics second line');
  });

  testWidgets('music player shows the active live lyric below artwork', (
    tester,
  ) async {
    final template = TemplateCatalog.byId('music-player');
    final media = longMediaFor(template);
    const live = [
      TimedLyricLine(time: Duration.zero, text: 'Let me be your friend'),
      TimedLyricLine(time: Duration(seconds: 3), text: 'Baby, let me in'),
    ];

    await pumpTemplate(
      tester,
      template,
      media: media,
      liveTimedLyrics: live,
      audioPlaying: true,
      audioPosition: const Duration(seconds: 3),
      width: 340,
      height: 340 / template.aspectRatio,
    );
    expect(find.text('Baby, let me in'), findsOneWidget);
    expect(find.text('Let me be your friend'), findsNothing);
    expectTemplateClean(tester, 'music player live lyrics');
  });
}
