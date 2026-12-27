import 'package:flutter/material.dart';

import '../../../../core/models/canvas_layer.dart';
import '../../../../core/models/card_design.dart';
import '../../../../core/services/image_pick_service.dart';
import '../../../../shared/theme/showcard_tokens.dart';
import '../../../../shared/widgets/image_ref.dart';
import '../../../templates/domain/template_definition.dart';
import '../color_picker_dialog.dart';
import 'layer_canvas.dart';

class InspectorSection extends StatelessWidget {
  const InspectorSection(
    this.title, {
    required this.child,
    this.trailing,
    super.key,
  });
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title.toUpperCase(), style: ShowcardType.eyebrow),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class InspectorSlider extends StatelessWidget {
  const InspectorSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.display,
    this.divisions,
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String? display;
  final int? divisions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ShowcardTokens.textSoft,
                ),
              ),
            ),
            Text(
              display ?? value.toStringAsFixed(2),
              style: ShowcardType.mono.copyWith(
                fontSize: 12,
                color: ShowcardTokens.muted,
              ),
            ),
          ],
        ),
        SizedBox(
          height: 30,
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class InspectorColorField extends StatelessWidget {
  const InspectorColorField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.onReset,
    this.allowAlpha = false,
    super.key,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final String? subtitle;
  final VoidCallback? onReset;
  final bool allowAlpha;

  @override
  Widget build(BuildContext context) {
    final alpha = (value >> 24) & 0xFF;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  subtitle ??
                      (allowAlpha
                          ? '${hexForColor(value)} · ${(alpha / 255 * 100).round()}%'
                          : hexForColor(value)),
                  style: ShowcardType.mono.copyWith(
                    fontSize: 11.5,
                    color: ShowcardTokens.muted,
                  ),
                ),
              ],
            ),
          ),
          if (onReset != null)
            IconButton(
              tooltip: 'Use template default',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.restart_alt_rounded,
                size: 17,
                color: ShowcardTokens.muted,
              ),
              onPressed: onReset,
            ),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              final picked = await showCardColorPicker(
                context,
                title: label,
                initialValue: value,
                allowAlpha: allowAlpha,
              );
              if (picked != null) onChanged(picked);
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: alpha == 0 ? Colors.transparent : Color(value),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: alpha == 0
                  ? const Icon(
                      Icons.block_rounded,
                      size: 14,
                      color: ShowcardTokens.muted,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class InspectorChoice<T> extends StatelessWidget {
  const InspectorChoice({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (value, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onSelected(value),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
      ],
    );
  }
}

class InspectorSwitch extends StatelessWidget {
  const InspectorSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: ShowcardType.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class LayerInspector extends StatelessWidget {
  const LayerInspector({
    required this.layer,
    required this.onChanged,
    required this.onDuplicate,
    required this.onDelete,
    super.key,
  });

  final CanvasLayer layer;
  final ValueChanged<CanvasLayer> onChanged;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final typeLabel = switch (layer.type) {
      LayerType.text => 'TEXT LAYER',
      LayerType.image => 'IMAGE LAYER',
      LayerType.shape => 'SHAPE LAYER',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    typeLabel,
                    style: ShowcardType.eyebrow.copyWith(color: accent),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    layer.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShowcardType.title(context, size: 16),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Duplicate layer',
              icon: const Icon(Icons.copy_all_outlined, size: 18),
              onPressed: onDuplicate,
            ),
            IconButton(
              tooltip: 'Delete layer',
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: ShowcardTokens.danger,
              ),
              onPressed: onDelete,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (layer.locked)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_rounded,
                  size: 14,
                  color: ShowcardTokens.muted,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'This layer is locked.',
                    style: ShowcardType.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () => onChanged(layer.copyWith(locked: false)),
                  child: const Text('UNLOCK'),
                ),
              ],
            ),
          ),
        if (layer.type == LayerType.text) _textControls(),
        if (layer.type == LayerType.image) _imageControls(),
        if (layer.type == LayerType.shape) _shapeControls(),
        InspectorSection(
          'Transform',
          child: Column(
            children: [
              InspectorSlider(
                label: 'Position X',
                value: layer.x,
                min: -0.2,
                max: 1.0,
                display: '${(layer.x * 100).round()}%',
                onChanged: (v) => onChanged(layer.copyWith(x: v)),
              ),
              InspectorSlider(
                label: 'Position Y',
                value: layer.y,
                min: -0.2,
                max: 1.0,
                display: '${(layer.y * 100).round()}%',
                onChanged: (v) => onChanged(layer.copyWith(y: v)),
              ),
              InspectorSlider(
                label: 'Width',
                value: layer.width,
                min: 0.04,
                max: 1.0,
                display: '${(layer.width * 100).round()}%',
                onChanged: (v) => onChanged(layer.copyWith(width: v)),
              ),
              InspectorSlider(
                label: 'Height',
                value: layer.height,
                min: 0.04,
                max: 1.0,
                display: '${(layer.height * 100).round()}%',
                onChanged: (v) => onChanged(layer.copyWith(height: v)),
              ),
              InspectorSlider(
                label: 'Rotation',
                value: layer.rotation.clamp(-180, 180),
                min: -180,
                max: 180,
                divisions: 72,
                display: '${layer.rotation.round()}°',
                onChanged: (v) => onChanged(layer.copyWith(rotation: v)),
              ),
              InspectorSlider(
                label: 'Opacity',
                value: layer.opacity,
                min: 0.05,
                max: 1.0,
                display: '${(layer.opacity * 100).round()}%',
                onChanged: (v) => onChanged(layer.copyWith(opacity: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _textControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InspectorSection(
          'Text',
          child: _LayerTextEditor(layer: layer, onChanged: onChanged),
        ),
        InspectorSection(
          'Typeface',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InspectorChoice<String>(
                options: const [
                  ('sans', 'Sans'),
                  ('serif', 'Serif'),
                  ('mono', 'Mono'),
                  ('condensed', 'Condensed'),
                ],
                selected: layer.fontFamily,
                onSelected: (v) => onChanged(layer.copyWith(fontFamily: v)),
              ),
              const SizedBox(height: 8),
              InspectorChoice<int>(
                options: const [
                  (300, 'Light'),
                  (400, 'Regular'),
                  (600, 'Semibold'),
                  (700, 'Bold'),
                  (900, 'Black'),
                ],
                selected: layer.fontWeight.clamp(300, 900) >= 900
                    ? 900
                    : layer.fontWeight >= 700
                    ? 700
                    : layer.fontWeight >= 600
                    ? 600
                    : layer.fontWeight >= 400
                    ? 400
                    : 300,
                onSelected: (v) => onChanged(layer.copyWith(fontWeight: v)),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: ShowcardTokens.raised,
                  borderRadius: BorderRadius.circular(
                    ShowcardTokens.radiusSmall,
                  ),
                  border: Border.all(color: ShowcardTokens.line),
                ),
                child: Text(
                  'Aa Showcard',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: layerFontFamily(layer.fontFamily),
                    fontWeight: FontWeight
                        .values[((layer.fontWeight ~/ 100) - 1).clamp(0, 8)],
                    fontSize: 22,
                    letterSpacing: layer.letterSpacing,
                    color: Color(layer.color).withValues(alpha: 1),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              InspectorSlider(
                label: 'Font size',
                value: layer.fontSize,
                min: CanvasLayer.minFontSize,
                max: CanvasLayer.maxFontSize,
                display: '${(layer.fontSize * 100).round()}',
                onChanged: (v) => onChanged(layer.copyWith(fontSize: v)),
              ),
              InspectorSlider(
                label: 'Letter spacing',
                value: layer.letterSpacing,
                min: -3,
                max: 12,
                display: layer.letterSpacing.toStringAsFixed(1),
                onChanged: (v) => onChanged(layer.copyWith(letterSpacing: v)),
              ),
              InspectorSlider(
                label: 'Line height',
                value: layer.lineHeight,
                min: 0.8,
                max: 2.0,
                display: '${layer.lineHeight.toStringAsFixed(2)}×',
                onChanged: (v) => onChanged(layer.copyWith(lineHeight: v)),
              ),
              InspectorChoice<LayerTextAlign>(
                options: const [
                  (LayerTextAlign.left, 'Left'),
                  (LayerTextAlign.center, 'Center'),
                  (LayerTextAlign.right, 'Right'),
                ],
                selected: layer.align,
                onSelected: (v) => onChanged(layer.copyWith(align: v)),
              ),
              InspectorSwitch(
                label: 'Uppercase',
                value: layer.uppercase,
                onChanged: (v) => onChanged(layer.copyWith(uppercase: v)),
              ),
            ],
          ),
        ),
        InspectorSection(
          'Color & effects',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InspectorSwitch(
                label: 'Gradient fill',
                subtitle: 'Blend two colors across the text',
                value: layer.useGradient,
                onChanged: (v) => onChanged(layer.copyWith(useGradient: v)),
              ),
              if (layer.useGradient) ...[
                InspectorColorField(
                  label: 'Gradient start',
                  value: layer.gradientStart,
                  onChanged: (v) => onChanged(layer.copyWith(gradientStart: v)),
                ),
                InspectorColorField(
                  label: 'Gradient end',
                  value: layer.gradientEnd,
                  onChanged: (v) => onChanged(layer.copyWith(gradientEnd: v)),
                ),
              ] else
                InspectorColorField(
                  label: 'Text color',
                  value: layer.color,
                  allowAlpha: true,
                  onChanged: (v) => onChanged(layer.copyWith(color: v)),
                ),
              InspectorSwitch(
                label: 'Drop shadow',
                subtitle: 'Soft shadow behind the letters',
                value: layer.shadow,
                onChanged: (v) => onChanged(layer.copyWith(shadow: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imageControls() {
    return InspectorSection(
      'Image',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LayerUrlEditor(layer: layer, onChanged: onChanged),
          const SizedBox(height: 8),
          Text(
            'Leave both empty to use the artwork of the source media. Use the picker for gallery/files or paste a direct link.',
            style: ShowcardType.bodySmall,
          ),
          const SizedBox(height: 10),
          InspectorSlider(
            label: 'Corner radius',
            value: layer.imageRadius,
            min: 0,
            max: 0.25,
            display: '${(layer.imageRadius * 100).round()}',
            onChanged: (v) => onChanged(layer.copyWith(imageRadius: v)),
          ),
        ],
      ),
    );
  }

  Widget _shapeControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InspectorSection(
          'Shape',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InspectorChoice<LayerShape>(
                options: const [
                  (LayerShape.rectangle, 'Rectangle'),
                  (LayerShape.circle, 'Circle'),
                  (LayerShape.pill, 'Pill'),
                  (LayerShape.line, 'Line'),
                  (LayerShape.gradient, 'Gradient'),
                ],
                selected: layer.shape,
                onSelected: (v) => onChanged(layer.copyWith(shape: v)),
              ),
              const SizedBox(height: 12),
              if (layer.shape == LayerShape.gradient)
                Column(
                  children: [
                    InspectorColorField(
                      label: 'Gradient start',
                      value: layer.gradientStart,
                      onChanged: (v) =>
                          onChanged(layer.copyWith(gradientStart: v)),
                    ),
                    InspectorColorField(
                      label: 'Gradient end',
                      value: layer.gradientEnd,
                      onChanged: (v) =>
                          onChanged(layer.copyWith(gradientEnd: v)),
                    ),
                  ],
                )
              else if (layer.shape == LayerShape.line)
                InspectorColorField(
                  label: 'Line color',
                  value: layer.borderColor == 0
                      ? layer.fillColor
                      : layer.borderColor,
                  onChanged: (v) =>
                      onChanged(layer.copyWith(borderColor: v, fillColor: v)),
                )
              else ...[
                InspectorColorField(
                  label: 'Fill',
                  value: layer.fillColor,
                  allowAlpha: true,
                  onChanged: (v) => onChanged(layer.copyWith(fillColor: v)),
                ),
                const SizedBox(height: 4),
                InspectorColorField(
                  label: 'Border color',
                  value: layer.borderColor,
                  allowAlpha: true,
                  onChanged: (v) => onChanged(layer.copyWith(borderColor: v)),
                ),
              ],
            ],
          ),
        ),
        if (layer.shape != LayerShape.gradient &&
            layer.shape != LayerShape.line) ...[
          InspectorSlider(
            label: 'Corner radius',
            value: layer.imageRadius,
            min: 0,
            max: 0.25,
            display: '${(layer.imageRadius * 100).round()}',
            onChanged: (v) => onChanged(layer.copyWith(imageRadius: v)),
          ),
          InspectorSlider(
            label: 'Border width',
            value: layer.borderWidth,
            min: 0,
            max: 12,
            display: layer.borderWidth.toStringAsFixed(1),
            onChanged: (v) => onChanged(layer.copyWith(borderWidth: v)),
          ),
        ],
      ],
    );
  }
}

class _LayerTextEditor extends StatefulWidget {
  const _LayerTextEditor({required this.layer, required this.onChanged});
  final CanvasLayer layer;
  final ValueChanged<CanvasLayer> onChanged;

  @override
  State<_LayerTextEditor> createState() => _LayerTextEditorState();
}

class _LayerTextEditorState extends State<_LayerTextEditor> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.layer.text,
  );

  @override
  void didUpdateWidget(covariant _LayerTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layer.id != widget.layer.id ||
        (oldWidget.layer.text != widget.layer.text &&
            widget.layer.text != _controller.text)) {
      _controller.text = widget.layer.text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      maxLines: 3,
      minLines: 1,
      maxLength: 180,
      onChanged: (value) =>
          widget.onChanged(widget.layer.copyWith(text: value)),
      decoration: const InputDecoration(
        hintText: 'Type your words…',
        counterText: '',
      ),
    );
  }
}

class _LayerUrlEditor extends StatefulWidget {
  const _LayerUrlEditor({required this.layer, required this.onChanged});
  final CanvasLayer layer;
  final ValueChanged<CanvasLayer> onChanged;

  @override
  State<_LayerUrlEditor> createState() => _LayerUrlEditorState();
}

class _LayerUrlEditorState extends State<_LayerUrlEditor> {
  late final TextEditingController _controller = TextEditingController(
    text: isPickedImageRef(widget.layer.url) ? '' : widget.layer.url,
  );
  bool _picking = false;

  bool get _isPicked => isPickedImageRef(widget.layer.url);

  @override
  void didUpdateWidget(covariant _LayerUrlEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layer.id != widget.layer.id ||
        oldWidget.layer.url != widget.layer.url) {
      final next = isPickedImageRef(widget.layer.url) ? '' : widget.layer.url;
      if (next != _controller.text) _controller.text = next;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final ref = await pickImageReference();
      if (!mounted || ref == null) return;
      _controller.clear();
      widget.onChanged(widget.layer.copyWith(url: ref));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            onChanged: (value) =>
                widget.onChanged(widget.layer.copyWith(url: value.trim())),
            decoration: InputDecoration(
              hintText: _isPicked ? 'Picked image' : 'https://image-url',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Choose image',
          onPressed: _picking ? null : _pick,
          icon: _picking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.photo_library_outlined, size: 19),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class CanvasInspector extends StatelessWidget {
  const CanvasInspector({
    required this.template,
    required this.design,
    required this.onChanged,
    required this.onPickTemplate,
    required this.onReset,
    super.key,
  });

  final TemplateDefinition template;
  final CardDesign design;
  final ValueChanged<CardDesign> onChanged;
  final VoidCallback onPickTemplate;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    const ratios = <String, double>{
      '9:16': 9 / 16,
      '3:4': 0.75,
      '4:5': 0.8,
      '1:1': 1.0,
      '16:9': 16 / 9,
    };
    final currentAspect = design.aspectRatio ?? template.aspectRatio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CANVAS', style: ShowcardType.eyebrow),
                  const SizedBox(height: 2),
                  Text(
                    template.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShowcardType.title(context, size: 16),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: onPickTemplate,
              icon: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: const Text('Template'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        InspectorSection(
          'Format',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InspectorChoice<double?>(
                options: [
                  (null, 'Template ${template.aspectRatio.toStringAsFixed(2)}'),
                  for (final entry in ratios.entries) (entry.value, entry.key),
                ],
                selected:
                    design.aspectRatio == null ||
                        !ratios.values.any(
                              (v) => (v - currentAspect).abs() < 0.01,
                            ) &&
                            design.aspectRatio == null
                    ? null
                    : design.aspectRatio,
                onSelected: (value) => onChanged(
                  value == null
                      ? design.copyWith(clearAspectRatio: true)
                      : design.copyWith(aspectRatio: value),
                ),
              ),
              const SizedBox(height: 12),
              InspectorSlider(
                label: 'Corner radius',
                value: design.cornerRadius ?? 18,
                min: CardDesign.minCornerRadius,
                max: CardDesign.maxCornerRadius,
                divisions: 24,
                display: '${(design.cornerRadius ?? 18).round()}',
                onChanged: (v) => onChanged(design.copyWith(cornerRadius: v)),
              ),
              InspectorSlider(
                label: 'Artwork zoom',
                value: design.artworkZoom,
                min: CardDesign.minArtworkZoom,
                max: CardDesign.maxArtworkZoom,
                display: '${design.artworkZoom.toStringAsFixed(2)}×',
                onChanged: (v) => onChanged(design.copyWith(artworkZoom: v)),
              ),
            ],
          ),
        ),
        InspectorSection(
          'Background & palette',
          child: Column(
            children: [
              InspectorColorField(
                label: 'Background',
                value: design.backgroundColor ?? template.backgroundColor,
                subtitle: design.backgroundColor == null
                    ? 'Template ${hexForColor(template.backgroundColor)}'
                    : null,
                onReset: design.backgroundColor == null
                    ? null
                    : () => onChanged(
                        design.copyWith(
                          backgroundColor: template.backgroundColor,
                        ),
                      ),
                onChanged: (v) =>
                    onChanged(design.copyWith(backgroundColor: v)),
              ),
              InspectorColorField(
                label: 'Primary accent',
                value: design.primaryColor ?? template.primaryColor,
                subtitle: design.primaryColor == null
                    ? 'Template ${hexForColor(template.primaryColor)}'
                    : null,
                onReset: design.primaryColor == null
                    ? null
                    : () => onChanged(
                        design.copyWith(primaryColor: template.primaryColor),
                      ),
                onChanged: (v) => onChanged(design.copyWith(primaryColor: v)),
              ),
              InspectorColorField(
                label: 'Secondary accent',
                value: design.secondaryColor ?? template.secondaryColor,
                subtitle: design.secondaryColor == null
                    ? 'Template ${hexForColor(template.secondaryColor)}'
                    : null,
                onReset: design.secondaryColor == null
                    ? null
                    : () => onChanged(
                        design.copyWith(
                          secondaryColor: template.secondaryColor,
                        ),
                      ),
                onChanged: (v) => onChanged(design.copyWith(secondaryColor: v)),
              ),
              InspectorColorField(
                label: 'Text',
                value: design.textColor ?? 0xFFFFFFFF,
                subtitle: design.textColor == null ? 'Template default' : null,
                onReset: design.textColor == null
                    ? null
                    : () => onChanged(design.copyWith(textColor: 0xFFFFFFFF)),
                onChanged: (v) => onChanged(design.copyWith(textColor: v)),
              ),
            ],
          ),
        ),
        InspectorSection(
          'Title treatment',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InspectorSwitch(
                label: 'Gradient title',
                subtitle: 'Blend two colors across the template headline',
                value: design.useGradientText,
                onChanged: (v) =>
                    onChanged(design.copyWith(useGradientText: v)),
              ),
              if (design.useGradientText) ...[
                InspectorColorField(
                  label: 'Gradient start',
                  value: design.gradientStart,
                  onChanged: (v) =>
                      onChanged(design.copyWith(gradientStart: v)),
                ),
                InspectorColorField(
                  label: 'Gradient end',
                  value: design.gradientEnd,
                  onChanged: (v) => onChanged(design.copyWith(gradientEnd: v)),
                ),
              ],
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onReset,
            icon: const Icon(Icons.restart_alt_rounded, size: 16),
            label: const Text('RESET TEMPLATE DESIGN'),
          ),
        ),
      ],
    );
  }
}
