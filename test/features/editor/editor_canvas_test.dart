import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/canvas_layer.dart';
import 'package:showcard/core/models/card_design.dart';
import 'package:showcard/features/editor/presentation/widgets/editor_canvas.dart';
import 'package:showcard/features/templates/data/template_catalog.dart';
import 'package:showcard/shared/theme/showcard_theme.dart';

void main() {
  const layer = CanvasLayer(
    id: 'caption',
    type: LayerType.text,
    name: 'Caption',
    text: 'Midnight Echoes',
    y: 0.3,
  );

  Widget host({
    String? selectedId,
    bool previewMode = false,
    GlobalKey? captureKey,
    required ValueChanged<String?> onSelect,
    required ValueChanged<CanvasLayer> onChanged,
  }) {
    return MaterialApp(
      theme: ShowcardTheme.dark(),
      home: Scaffold(
        body: SizedBox(
          width: 420,
          height: 420,
          child: EditorCanvas(
            template: TemplateCatalog.byId('minimal'),
            design: const CardDesign(),
            layers: const [layer],
            selectedLayerId: selectedId,
            captureKey: captureKey ?? GlobalKey(),
            previewMode: previewMode,
            onSelect: onSelect,
            onLayerChanged: onChanged,
          ),
        ),
      ),
    );
  }

  testWidgets('renders layers and reports selection on tap', (tester) async {
    String? selected;
    await tester.pumpWidget(
      host(onSelect: (id) => selected = id, onChanged: (_) {}),
    );
    expect(find.text('Midnight Echoes'), findsOneWidget);
    await tester.tap(find.text('Midnight Echoes'));
    expect(selected, 'caption');
  });

  testWidgets('drags a layer and emits updated position', (tester) async {
    CanvasLayer? updated;
    await tester.pumpWidget(
      host(
        selectedId: 'caption',
        onSelect: (_) {},
        onChanged: (value) => updated = value,
      ),
    );
    await tester.drag(find.text('Midnight Echoes'), const Offset(24, 18));
    await tester.pump();
    expect(updated, isNotNull);
    expect(updated!.id, 'caption');
    expect(updated!.x, greaterThan(layer.x));
    expect(updated!.y, greaterThan(layer.y));
  });

  testWidgets(
    'shows selection handles when selected and hides them in preview mode',
    (tester) async {
      await tester.pumpWidget(
        host(selectedId: 'caption', onSelect: (_) {}, onChanged: (_) {}),
      );
      expect(find.byIcon(Icons.rotate_right_rounded), findsOneWidget);
      expect(find.byIcon(Icons.south_east_rounded), findsOneWidget);

      await tester.pumpWidget(
        host(previewMode: true, onSelect: (_) {}, onChanged: (_) {}),
      );
      expect(find.text('PREVIEW'), findsOneWidget);
      expect(find.byIcon(Icons.rotate_right_rounded), findsNothing);
      expect(find.text('100%'), findsNothing);
    },
  );

  testWidgets(
    'attaches the capture key to the RepaintBoundary used for export',
    (tester) async {
      final captureKey = GlobalKey();
      await tester.pumpWidget(
        host(captureKey: captureKey, onSelect: (_) {}, onChanged: (_) {}),
      );
      expect(captureKey.currentContext, isNotNull);
      expect(
        captureKey.currentContext!.findRenderObject(),
        isA<RenderRepaintBoundary>(),
      );
    },
  );
}
