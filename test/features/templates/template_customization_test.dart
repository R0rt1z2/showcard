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

void main() {
  testWidgets(
    'every template renders the universal metadata, description and alignment',
    (tester) async {
      for (final template in TemplateCatalog.all) {
        final media = _mediaFor(template);
        const overview =
            'Studio description that must appear on every template.';
        const title = 'Universal Studio Title';
        const subtitle = 'Universal subtitle line';
        for (final alignment in CardTextAlign.values) {
          await pumpTemplate(
            tester,
            template,
            media: media,
            title: title,
            subtitle: subtitle,
            design: CardDesign(
              showDescription: true,
              overview: overview,
              lyrics: 'A separate lyric line',
              textAlign: alignment,
            ),
            width: 300,
            height: 300 / template.aspectRatio,
          );
          expectTemplateClean(tester, '${template.id} alignment $alignment');
          expect(
            find.text(title),
            findsWidgets,
            reason: '${template.id} title',
          );
          expect(
            find.text(subtitle),
            findsWidgets,
            reason: '${template.id} subtitle',
          );
          expect(
            find.text(media.displayType.toUpperCase()),
            findsWidgets,
            reason: '${template.id} category',
          );
          expect(
            find.text(media.genres),
            findsWidgets,
            reason: '${template.id} genres',
          );
          expect(
            find.text(overview),
            findsOneWidget,
            reason: '${template.id} description',
          );

          final expected = switch (alignment) {
            CardTextAlign.left => TextAlign.left,
            CardTextAlign.center => TextAlign.center,
            CardTextAlign.right => TextAlign.right,
          };
          for (final text in [title, overview]) {
            final widgets = tester.widgetList<Text>(find.text(text));
            expect(widgets, isNotEmpty);
            expect(
              widgets.every((widget) => widget.textAlign == expected),
              isTrue,
              reason: '${template.id} $text alignment $alignment',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'top, middle and bottom text positions move text on every template',
    (tester) async {
      for (final template in TemplateCatalog.all) {
        final height = 300 / template.aspectRatio;
        final centers = <CardTextPosition, double>{};
        for (final position in CardTextPosition.values) {
          await pumpTemplate(
            tester,
            template,
            media: _mediaFor(template),
            design: CardDesign(
              showDescription: true,
              overview: 'Position Probe Description',
              lyrics: 'A separate lyric line',
              textPosition: position,
              textAlign: CardTextAlign.center,
            ),
            width: 300,
            height: height,
          );
          expectTemplateClean(tester, '${template.id} position $position');
          final titleFinder = find.text('Position Probe Description');
          expect(
            titleFinder,
            findsOneWidget,
            reason: '${template.id} position $position description',
          );
          final rect = tester.getRect(titleFinder);
          centers[position] = rect.center.dy;
        }
        expect(
          centers[CardTextPosition.middle]!,
          greaterThan(centers[CardTextPosition.top]!),
          reason: '${template.id}: middle text should sit below top text',
        );
        expect(
          centers[CardTextPosition.bottom]!,
          greaterThan(centers[CardTextPosition.middle]!),
          reason: '${template.id}: bottom text should sit below middle text',
        );
      }
    },
  );

  testWidgets('description can be hidden on every template', (tester) async {
    for (final template in TemplateCatalog.all) {
      await pumpTemplate(
        tester,
        template,
        media: _mediaFor(template),
        design: const CardDesign(
          overview: 'Hidden studio description',
          lyrics: 'A separate lyric line',
          showDescription: false,
        ),
        width: 300,
        height: 300 / template.aspectRatio,
      );
      expectTemplateClean(tester, '${template.id} hidden description');
      expect(
        find.text('Hidden studio description'),
        findsNothing,
        reason: '${template.id} should hide the description when disabled',
      );
    }
  });

  testWidgets('custom gradient background applies to every template', (
    tester,
  ) async {
    const start = 0xFF112233;
    const end = 0xFF445566;
    for (final template in TemplateCatalog.all) {
      await pumpTemplate(
        tester,
        template,
        media: _mediaFor(template),
        design: const CardDesign(
          backgroundType: CardBackgroundType.gradient,
          bgGradientStart: start,
          bgGradientEnd: end,
          backgroundOpacity: 1,
        ),
        width: 300,
        height: 300 / template.aspectRatio,
      );
      expectTemplateClean(tester, '${template.id} gradient background');
      var found = false;
      for (final box in tester.widgetList<DecoratedBox>(
        find.byType(DecoratedBox),
      )) {
        final decoration = box.decoration;
        if (decoration is! BoxDecoration ||
            decoration.gradient is! LinearGradient) {
          continue;
        }
        final colors = (decoration.gradient as LinearGradient).colors;
        if (colors.length == 2 &&
            (colors[0].toARGB32() & 0xFFFFFF) == (start & 0xFFFFFF) &&
            (colors[1].toARGB32() & 0xFFFFFF) == (end & 0xFFFFFF)) {
          found = true;
          break;
        }
      }
      expect(
        found,
        isTrue,
        reason: '${template.id} should render the custom gradient backdrop',
      );
    }
  });

  testWidgets(
    'custom text colour and font apply consistently on every template',
    (tester) async {
      const customColor = 0xFF12AB34;
      for (final template in TemplateCatalog.all) {
        await pumpTemplate(
          tester,
          template,
          media: _mediaFor(template),
          title: 'Color Probe',
          design: const CardDesign(
            showDescription: true,
            overview: 'Color probe description',
            textColor: customColor,
            font: CardFontChoice.mono,
            applyFontToAll: true,
          ),
          width: 300,
          height: 300 / template.aspectRatio,
        );
        expectTemplateClean(tester, '${template.id} custom type');
        for (final text in ['Color Probe', 'Color probe description']) {
          final widgets = tester.widgetList<Text>(find.text(text));
          expect(widgets, isNotEmpty, reason: '${template.id} $text');
          for (final widget in widgets) {
            final color = widget.style?.color;
            expect(color, isNotNull, reason: '${template.id} $text colour');
            expect(
              color!.toARGB32() & 0xFFFFFF,
              customColor & 0xFFFFFF,
              reason: '${template.id} $text colour',
            );
            expect(
              widget.style?.fontFamily,
              'monospace',
              reason: '${template.id} $text font',
            );
          }
        }
      }
    },
  );

  testWidgets('CD disc uses the full-face custom image and optional spin', (
    tester,
  ) async {
    final template = TemplateCatalog.all.firstWhere(
      (item) => item.layout.name == 'cdJewelCase',
    );
    await pumpTemplate(
      tester,
      template,
      media: longMediaFor(template),
      design: const CardDesign(cdDiscImageUrl: _tinyPng, cdSpin: true),
      width: 300,
      height: 300,
    );
    final image = tester.widget<Artwork>(
      find.byWidgetPredicate(
        (widget) => widget is Artwork && widget.url == _tinyPng,
      ),
    );
    expect(image.fit, BoxFit.cover);
    final imageFinder = find.byWidget(image);
    expect(
      find.ancestor(of: imageFinder, matching: find.byType(ClipOval)),
      findsWidgets,
      reason: 'custom disc artwork should be clipped to the round disc face',
    );
    final size = tester.getSize(imageFinder);
    expect(size.width, closeTo(300 * 0.46, 0.1));
    expect(size.height, closeTo(300 * 0.46, 0.1));
    expect(find.byType(RotationTransition), findsOneWidget);

    await pumpTemplate(
      tester,
      template,
      media: longMediaFor(template),
      design: const CardDesign(cdSpin: false),
      width: 300,
      height: 300,
    );
    expect(find.byType(RotationTransition), findsNothing);
  });

  testWidgets(
    'vinyl record body, label colour and label image are independent',
    (tester) async {
      final template = TemplateCatalog.all.firstWhere(
        (item) => item.layout.name == 'vinylExperience',
      );
      const recordColor = 0xFFCC3344;
      const labelColor = 0xFF22AA66;
      await pumpTemplate(
        tester,
        template,
        media: longMediaFor(template),
        design: const CardDesign(
          vinylRecordColor: recordColor,
          vinylLabelColor: labelColor,
          vinylLabelImageUrl: _tinyPng,
          vinylSpin: true,
        ),
        width: 300,
        height: 300,
      );
      var sawRecordBody = false;
      var sawLabelColor = false;
      for (final container in tester.widgetList<Container>(
        find.byType(Container),
      )) {
        final decoration = container.decoration;
        if (decoration is! BoxDecoration) continue;
        final gradient = decoration.gradient;
        if (gradient is RadialGradient && gradient.colors.length > 1) {
          if ((gradient.colors[1].toARGB32() & 0xFFFFFF) ==
              (recordColor & 0xFFFFFF)) {
            sawRecordBody = true;
          }
        }
        if (gradient is LinearGradient && gradient.colors.isNotEmpty) {
          if ((gradient.colors.first.toARGB32() & 0xFFFFFF) ==
              (labelColor & 0xFFFFFF)) {
            sawLabelColor = true;
          }
        }
      }
      expect(
        sawRecordBody,
        isTrue,
        reason: 'vinyl disc body should use the chosen colour',
      );
      expect(
        sawLabelColor,
        isTrue,
        reason: 'vinyl label should use the chosen colour',
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Artwork && widget.url == _tinyPng,
        ),
        findsOneWidget,
      );
      expect(find.byType(RotationTransition), findsOneWidget);

      await pumpTemplate(
        tester,
        template,
        media: longMediaFor(template),
        design: const CardDesign(vinylSpin: false),
        width: 300,
        height: 300,
      );
      expect(find.byType(RotationTransition), findsNothing);
    },
  );

  testWidgets('export artwork is sharp, cached at 1080 px and fully visible', (
    tester,
  ) async {
    final template = TemplateCatalog.all.firstWhere(
      (template) => template.id == 'vinyl-experience',
    );
    await pumpTemplate(
      tester,
      template,
      media: _mediaFor(template),
      width: 380,
      height: 380,
      exportQuality: true,
      vinylTurns: 0,
    );

    final cover = tester.widget<Artwork>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Artwork &&
            widget.url == _tinyPng &&
            widget.cacheWidth == 1080,
      ),
    );
    expect(cover.filterQuality, FilterQuality.high);
    expect(cover.fadeIn, isFalse);
  });
}
