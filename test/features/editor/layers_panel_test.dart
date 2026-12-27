import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/canvas_layer.dart';
import 'package:showcard/features/editor/presentation/widgets/layers_panel.dart';
import 'package:showcard/shared/theme/showcard_theme.dart';

void main() {
  const textLayer = CanvasLayer(
    id: 't',
    type: LayerType.text,
    name: 'Headline',
    text: 'Hello',
  );
  const shapeLayer = CanvasLayer(
    id: 's',
    type: LayerType.shape,
    name: 'Glow bar',
    locked: false,
  );

  Widget host({
    List<CanvasLayer> layers = const [textLayer, shapeLayer],
    String? selectedId,
    required ValueChanged<String?> onSelect,
    required ValueChanged<CanvasLayer> onToggleVisible,
    required ValueChanged<CanvasLayer> onToggleLock,
    required void Function(CanvasLayer, String) onRename,
    required ValueChanged<CanvasLayer> onDuplicate,
    required ValueChanged<CanvasLayer> onDelete,
    required void Function(int, int) onReorder,
    required ValueChanged<LayerType> onAdd,
  }) {
    return MaterialApp(
      theme: ShowcardTheme.dark(),
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 520,
          child: LayersPanel(
            layers: layers,
            selectedId: selectedId,
            onSelect: onSelect,
            onToggleVisible: onToggleVisible,
            onToggleLock: onToggleLock,
            onRename: onRename,
            onDuplicate: onDuplicate,
            onDelete: onDelete,
            onReorder: onReorder,
            onAdd: onAdd,
          ),
        ),
      ),
    );
  }

  testWidgets('lists the topmost layer first and selects layers', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      host(
        onSelect: (id) => selected = id,
        onToggleVisible: (_) {},
        onToggleLock: (_) {},
        onRename: (_, _) {},
        onDuplicate: (_) {},
        onDelete: (_) {},
        onReorder: (_, _) {},
        onAdd: (_) {},
      ),
    );
    final top = tester.getTopLeft(find.text('Glow bar'));
    final bottom = tester.getTopLeft(find.text('Headline'));
    expect(top.dy, lessThan(bottom.dy));

    await tester.tap(find.text('Headline'));
    expect(selected, 't');
  });

  testWidgets('adds, hides, locks, duplicates and deletes layers', (
    tester,
  ) async {
    LayerType? added;
    CanvasLayer? toggledVisible;
    CanvasLayer? toggledLock;
    CanvasLayer? duplicated;
    CanvasLayer? deleted;
    await tester.pumpWidget(
      host(
        onSelect: (_) {},
        onToggleVisible: (l) => toggledVisible = l,
        onToggleLock: (l) => toggledLock = l,
        onRename: (_, _) {},
        onDuplicate: (l) => duplicated = l,
        onDelete: (l) => deleted = l,
        onReorder: (_, _) {},
        onAdd: (type) => added = type,
      ),
    );
    await tester.tap(find.text('Text'));
    expect(added, LayerType.text);
    await tester.tap(find.text('Image'));
    expect(added, LayerType.image);

    await tester.tap(find.byTooltip('Hide layer').first);
    expect(toggledVisible?.id, 's');
    await tester.tap(find.byTooltip('Lock layer').first);
    expect(toggledLock?.id, 's');

    await tester.tap(find.byTooltip('Layer actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(duplicated?.id, 's');

    await tester.tap(find.byTooltip('Layer actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deleted?.id, 's');
  });

  testWidgets('renames a layer through the dialog', (tester) async {
    final renames = <String>[];
    await tester.pumpWidget(
      host(
        onSelect: (_) {},
        onToggleVisible: (_) {},
        onToggleLock: (_) {},
        onRename: (layer, name) => renames.add('${layer.id}:$name'),
        onDuplicate: (_) {},
        onDelete: (_) {},
        onReorder: (_, _) {},
        onAdd: (_) {},
      ),
    );
    await tester.tap(find.byTooltip('Layer actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Accent stripe');
    await tester.tap(find.text('Rename').last);
    await tester.pumpAndSettle();
    expect(renames, ['s:Accent stripe']);
  });

  testWidgets('shows an empty hint when there are no layers', (tester) async {
    await tester.pumpWidget(
      host(
        layers: const [],
        onSelect: (_) {},
        onToggleVisible: (_) {},
        onToggleLock: (_) {},
        onRename: (_, _) {},
        onDuplicate: (_) {},
        onDelete: (_) {},
        onReorder: (_, _) {},
        onAdd: (_) {},
      ),
    );
    expect(find.text('No layers yet'), findsOneWidget);
  });
}
