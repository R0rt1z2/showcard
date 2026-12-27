import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/templates/presentation/template_preview.dart';
import 'package:showcard/features/templates/presentation/templates_screen.dart';
import 'package:showcard/shared/theme/showcard_theme.dart';

void main() {
  testWidgets('Templates gallery renders equal square preview tiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ShowcardTheme.dark(),
          home: const TemplatesScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    final previews = tester
        .widgetList<TemplatePreview>(find.byType(TemplatePreview))
        .where((preview) => preview.aspectRatioOverride == 1.0)
        .toList();
    expect(previews.length, greaterThanOrEqualTo(4));

    final sizes = <Size>[];
    for (final preview in previews) {
      final finder = find.byWidget(preview);
      expect(finder, findsOneWidget);
      final size = tester.getSize(finder);
      expect(
        size.width,
        closeTo(size.height, 0.01),
        reason: '${preview.template.id} gallery tile must be square',
      );
      sizes.add(size);
    }
    for (final size in sizes) {
      expect(size.width, closeTo(sizes.first.width, 0.01));
    }
    expect(tester.takeException(), isNull);
  });
}
