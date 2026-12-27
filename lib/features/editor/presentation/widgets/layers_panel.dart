import 'package:flutter/material.dart';

import '../../../../core/models/canvas_layer.dart';
import '../../../../shared/theme/showcard_tokens.dart';
import '../../../../shared/widgets/surface_card.dart';

class LayersPanel extends StatelessWidget {
  const LayersPanel({
    required this.layers,
    required this.selectedId,
    required this.onSelect,
    required this.onToggleVisible,
    required this.onToggleLock,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
    required this.onReorder,
    required this.onAdd,
    super.key,
  });

  final List<CanvasLayer> layers;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final ValueChanged<CanvasLayer> onToggleVisible;
  final ValueChanged<CanvasLayer> onToggleLock;
  final void Function(CanvasLayer layer, String name) onRename;
  final ValueChanged<CanvasLayer> onDuplicate;
  final ValueChanged<CanvasLayer> onDelete;
  final void Function(int oldIndex, int newIndex) onReorder;
  final ValueChanged<LayerType> onAdd;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final display = layers.reversed.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text('LAYERS', style: ShowcardType.eyebrow),
              ),
              _AddButton(
                label: 'Text',
                icon: Icons.title_rounded,
                onTap: () => onAdd(LayerType.text),
              ),
              const SizedBox(width: 6),
              _AddButton(
                label: 'Image',
                icon: Icons.image_outlined,
                onTap: () => onAdd(LayerType.image),
              ),
              const SizedBox(width: 6),
              _AddButton(
                label: 'Shape',
                icon: Icons.crop_square_rounded,
                onTap: () => onAdd(LayerType.shape),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: display.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.layers_outlined,
                          color: ShowcardTokens.faint,
                          size: 30,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'No layers yet',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add text, an image or a shape. Drag on the canvas to place it.',
                          textAlign: TextAlign.center,
                          style: ShowcardType.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              : Theme(
                  data: Theme.of(context).copyWith(
                    canvasColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                  ),
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    proxyDecorator: (child, index, animation) => Material(
                      color: Colors.transparent,
                      elevation: 0,
                      child: child,
                    ),
                    itemCount: display.length,
                    onReorderItem: onReorder,
                    itemBuilder: (context, index) {
                      final layer = display[index];
                      final selected = layer.id == selectedId;
                      return _LayerRow(
                        key: ValueKey(layer.id),
                        index: index,
                        layer: layer,
                        selected: selected,
                        accent: accent,
                        onTap: () => onSelect(layer.id),
                        onToggleVisible: () => onToggleVisible(layer),
                        onToggleLock: () => onToggleLock(layer),
                        onRename: () => _rename(context, layer),
                        onDuplicate: () => onDuplicate(layer),
                        onDelete: () => onDelete(layer),
                      );
                    },
                  ),
                ),
        ),
        if (layers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              'Drag the grip to reorder · ${layers.where((l) => l.visible).length} visible',
              style: ShowcardType.bodySmall.copyWith(fontSize: 12.5),
            ),
          ),
      ],
    );
  }

  Future<void> _rename(BuildContext context, CanvasLayer layer) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameLayerDialog(initialName: layer.name),
    );
    if (name != null && name.trim().isNotEmpty) onRename(layer, name.trim());
  }
}

class _RenameLayerDialog extends StatefulWidget {
  const _RenameLayerDialog({required this.initialName});
  final String initialName;

  @override
  State<_RenameLayerDialog> createState() => _RenameLayerDialogState();
}

class _RenameLayerDialogState extends State<_RenameLayerDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename layer'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration: const InputDecoration(
          hintText: 'Layer name',
          counterText: '',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: ShowcardTokens.raised,
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusXs),
          border: Border.all(color: ShowcardTokens.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: ShowcardTokens.textSoft),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ShowcardTokens.textSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayerRow extends StatelessWidget {
  const _LayerRow({
    required this.index,
    required this.layer,
    required this.selected,
    required this.accent,
    required this.onTap,
    required this.onToggleVisible,
    required this.onToggleLock,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
    super.key,
  });

  final int index;
  final CanvasLayer layer;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onToggleVisible;
  final VoidCallback onToggleLock;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  IconData get _icon => switch (layer.type) {
    LayerType.text => Icons.title_rounded,
    LayerType.image => Icons.image_outlined,
    LayerType.shape => switch (layer.shape) {
      LayerShape.circle => Icons.circle_outlined,
      LayerShape.pill => Icons.rounded_corner_rounded,
      LayerShape.line => Icons.horizontal_rule_rounded,
      LayerShape.gradient => Icons.gradient_rounded,
      LayerShape.rectangle => Icons.crop_square_rounded,
    },
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Material(
        color: selected ? accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(ShowcardTokens.radiusXs),
        child: InkWell(
          borderRadius: BorderRadius.circular(ShowcardTokens.radiusXs),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.only(left: 4, right: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(ShowcardTokens.radiusXs),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: 0.45)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 17,
                      color: ShowcardTokens.faint,
                    ),
                  ),
                ),
                Icon(
                  _icon,
                  size: 16,
                  color: selected ? accent : ShowcardTokens.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    layer.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: layer.visible
                          ? ShowcardTokens.text
                          : ShowcardTokens.faint,
                    ),
                  ),
                ),
                _MiniIcon(
                  icon: layer.locked
                      ? Icons.lock_rounded
                      : Icons.lock_open_rounded,
                  tooltip: layer.locked ? 'Unlock layer' : 'Lock layer',
                  active: layer.locked,
                  onTap: onToggleLock,
                ),
                _MiniIcon(
                  icon: layer.visible
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  tooltip: layer.visible ? 'Hide layer' : 'Show layer',
                  active: !layer.visible,
                  onTap: onToggleVisible,
                ),
                PopupMenuButton<String>(
                  tooltip: 'Layer actions',
                  padding: EdgeInsets.zero,
                  iconSize: 17,
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: ShowcardTokens.muted,
                  ),
                  onSelected: (value) => switch (value) {
                    'rename' => onRename(),
                    'duplicate' => onDuplicate(),
                    _ => onDelete(),
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'rename',
                      height: 40,
                      child: Text('Rename'),
                    ),
                    PopupMenuItem(
                      value: 'duplicate',
                      height: 40,
                      child: Text('Duplicate'),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      height: 40,
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniIcon extends StatelessWidget {
  const _MiniIcon({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            icon,
            size: 16,
            color: active ? accent : ShowcardTokens.muted,
          ),
        ),
      ),
    );
  }
}
