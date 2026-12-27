import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';

import '../../support/template_fixtures.dart';

void main() {
  group('TemplatePreview never overflows', () {
    for (final template in TemplateCatalog.all) {
      testWidgets('${template.id} at native aspect and preview sizes', (
        tester,
      ) async {
        for (final width in const [84.0, 140.0, 220.0, 340.0]) {
          final height = width / template.aspectRatio;
          await pumpTemplate(
            tester,
            template,
            media: longMediaFor(template),
            width: width,
            height: height,
          );
          expectTemplateClean(
            tester,
            '${template.id} @ ${width.toStringAsFixed(0)}×${height.toStringAsFixed(0)}',
          );
        }
      });

      testWidgets('${template.id} survives editor aspect ratios', (
        tester,
      ) async {
        for (final ratio in const [9 / 16, 3 / 4, 4 / 5, 1.0, 16 / 9]) {
          for (final width in const [140.0, 280.0]) {
            await pumpTemplate(
              tester,
              template,
              media: longMediaFor(template),
              width: width,
              height: width / ratio,
            );
            expectTemplateClean(
              tester,
              '${template.id} @ ratio ${ratio.toStringAsFixed(2)} width $width',
            );
          }
        }
      });
    }

    testWidgets(
      'every template handles blank text, tiny tiles and large type',
      (tester) async {
        for (final template in TemplateCatalog.all) {
          for (final width in const [64.0, 100.0, 180.0]) {
            await pumpTemplate(
              tester,
              template,
              media: null,
              title: 'Untitled',
              subtitle: '',
              width: width,
              height: width / template.aspectRatio,
            );
            expectTemplateClean(tester, '${template.id} blank @ $width');
          }
          for (final design in const [
            CardDesign(textScale: 1.8),
            CardDesign(textScale: 0.6, letterSpacing: 10),
            CardDesign(
              textCase: CardTextCase.upper,
              useGradientText: true,
              showDescription: true,
              textAlign: CardTextAlign.center,
              textPosition: CardTextPosition.top,
            ),
          ]) {
            await pumpTemplate(
              tester,
              template,
              media: longMediaFor(template),
              design: design,
              width: 260,
              height: 260 / template.aspectRatio,
            );
            expectTemplateClean(tester, '${template.id} design variant @ 260');
          }
        }
      },
    );
  });
}
