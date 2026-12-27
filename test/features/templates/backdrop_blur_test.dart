import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/core/models/media_item.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';
import 'package:showcard/features/templates/domain/template_definition.dart';
import 'package:showcard/shared/widgets/artwork.dart';

import '../../support/template_fixtures.dart';

const _tinyPng =
    'data:image/png;base64,'
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

MediaItem _mediaFor(TemplateDefinition template) =>
    longMediaFor(template).copyWith(artworkUrl: _tinyPng);

void _expectSmoothBackdrop(WidgetTester tester, String label) {
  expectTemplateClean(tester, label);
  expect(
    find.byType(ImageFiltered),
    findsWidgets,
    reason: '$label should render a real blur filter',
  );
  final artworks = tester.widgetList<Artwork>(find.byType(Artwork)).toList();
  expect(artworks, isNotEmpty, reason: '$label artwork');
  for (final artwork in artworks) {
    expect(
      artwork.cacheWidth,
      isNull,
      reason:
          '$label should not decode blurred artwork from a tiny cacheWidth bitmap',
    );
  }
}

void main() {
  testWidgets('blur art background uses a smooth blur on universal layouts', (
    tester,
  ) async {
    final template = TemplateCatalog.all.firstWhere(
      (item) => item.layout == TemplateLayout.vinylExperience,
    );
    await pumpTemplate(
      tester,
      template,
      media: _mediaFor(template),
      design: const CardDesign(
        backgroundType: CardBackgroundType.blur,
        backgroundBlur: 26,
      ),
      width: 300,
      height: 300 / template.aspectRatio,
    );
    _expectSmoothBackdrop(tester, '${template.id} blur backdrop');
  });

  testWidgets('Classic Card template and blur backdrops use a smooth blur', (
    tester,
  ) async {
    final template = TemplateCatalog.all.firstWhere(
      (item) => item.layout == TemplateLayout.classicCard,
    );
    for (final type in const [
      CardBackgroundType.template,
      CardBackgroundType.blur,
    ]) {
      await pumpTemplate(
        tester,
        template,
        media: _mediaFor(template),
        design: CardDesign(backgroundType: type, backgroundBlur: 26),
        width: 300,
        height: 300,
      );
      _expectSmoothBackdrop(tester, 'Classic Card $type backdrop');
    }
  });

  testWidgets('audio visualizer backdrop uses a smooth blur', (tester) async {
    final template = TemplateCatalog.all.firstWhere(
      (item) => item.layout == TemplateLayout.audioVisualizer,
    );
    await pumpTemplate(
      tester,
      template,
      media: _mediaFor(template),
      width: 300,
      height: 300 / template.aspectRatio,
    );
    _expectSmoothBackdrop(tester, '${template.id} backdrop');
  });
}
