import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/models/canvas_layer.dart';
import '../../../../core/models/card_design.dart';
import '../../../../core/models/media_item.dart';
import '../../../../core/models/timed_lyric.dart';
import '../../../../shared/theme/showcard_tokens.dart';
import '../../../templates/domain/template_definition.dart';
import '../../../templates/presentation/template_preview.dart';
import 'layer_canvas.dart';

class EditorCanvas extends StatefulWidget {
  const EditorCanvas({
    required this.template,
    required this.design,
    required this.layers,
    required this.selectedLayerId,
    required this.captureKey,
    required this.onSelect,
    required this.onLayerChanged,
    this.media,
    this.title,
    this.subtitle,
    this.lines,
    this.previewMode = false,
    this.exportQuality = false,
    this.vinylTurns,
    this.audioBands = const [],
    this.audioLive = false,
    this.audioUnavailable = false,
    this.audioPlaying = false,
    this.audioPosition = Duration.zero,
    this.audioProgress = 0,
    this.timedLyrics = const [],
    this.liveTimedLyrics = const [],
    super.key,
  });

  final TemplateDefinition template;
  final CardDesign design;
  final List<CanvasLayer> layers;
  final String? selectedLayerId;
  final GlobalKey captureKey;
  final ValueChanged<String?> onSelect;
  final ValueChanged<CanvasLayer> onLayerChanged;
  final MediaItem? media;
  final String? title;
  final String? subtitle;
  final List<String>? lines;
  final bool previewMode;
  final bool exportQuality;

  final double? vinylTurns;

  final List<double> audioBands;
  final bool audioLive;
  final bool audioUnavailable;
  final bool audioPlaying;
  final Duration audioPosition;
  final double audioProgress;
  final List<TimedLyricLine> timedLyrics;
  final List<TimedLyricLine> liveTimedLyrics;

  @override
  State<EditorCanvas> createState() => _EditorCanvasState();
}

class _EditorCanvasState extends State<EditorCanvas> {
  final TransformationController _transform = TransformationController();
  final GlobalKey _cardKey = GlobalKey();
  double? _guideX;
  double? _guideY;
  double _zoom = 1;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  double get _aspect =>
      widget.design.aspectRatio ?? widget.template.aspectRatio;

  void _setZoom(double value) {
    final next = value.clamp(0.6, 3.0);
    final size = _cardKey.currentContext?.size;
    if (size == null) {
      setState(() => _zoom = next);
      return;
    }
    final focal = Offset(size.width / 2, size.height / 2);
    final matrix = Matrix4.identity()
      ..setEntry(0, 0, next)
      ..setEntry(1, 1, next)
      ..setEntry(0, 3, focal.dx * (1 - next))
      ..setEntry(1, 3, focal.dy * (1 - next));
    _transform.value = matrix;
    setState(() => _zoom = next);
  }

  void _resetZoom() {
    _transform.value = Matrix4.identity();
    setState(() => _zoom = 1);
  }

  CanvasLayer? get _selected {
    for (final layer in widget.layers) {
      if (layer.id == widget.selectedLayerId) return layer;
    }
    return null;
  }

  void _move(CanvasLayer layer, DragUpdateDetails details, double w, double h) {
    final dx = details.delta.dx / w;
    final dy = details.delta.dy / h;
    var nx = layer.x + dx;
    var ny = layer.y + dy;
    double? guideX;
    double? guideY;
    const threshold = 0.014;

    final xCandidates = <double>[
      0.5 - layer.width / 2,
      0.06,
      0.94 - layer.width,
    ];
    for (final other in widget.layers) {
      if (other.id == layer.id || !other.visible) continue;
      xCandidates.add(other.x + other.width / 2 - layer.width / 2);
    }
    for (final candidate in xCandidates) {
      if ((nx - candidate).abs() < threshold) {
        nx = candidate;
        guideX = candidate + layer.width / 2;
        break;
      }
    }
    final yCandidates = <double>[
      0.5 - layer.height / 2,
      0.06,
      0.94 - layer.height,
    ];
    for (final other in widget.layers) {
      if (other.id == layer.id || !other.visible) continue;
      yCandidates.add(other.y + other.height / 2 - layer.height / 2);
    }
    for (final candidate in yCandidates) {
      if ((ny - candidate).abs() < threshold) {
        ny = candidate;
        guideY = candidate + layer.height / 2;
        break;
      }
    }
    setState(() {
      _guideX = guideX;
      _guideY = guideY;
    });
    widget.onLayerChanged(layer.copyWith(x: nx, y: ny));
  }

  void _clearGuides() {
    if (_guideX != null || _guideY != null) {
      setState(() {
        _guideX = null;
        _guideY = null;
      });
    }
  }

  void _rotate(CanvasLayer layer, Offset globalPosition, double w, double h) {
    final box = _cardKey.currentContext?.findRenderObject();
    if (box is! RenderBox) return;
    final local = box.globalToLocal(globalPosition);
    final cx = (layer.x + layer.width / 2) * w;
    final cy = (layer.y + layer.height / 2) * h;
    final angle = math.atan2(local.dy - cy, local.dx - cx) * 180 / math.pi + 90;
    var deg = (angle + 180) % 360 - 180;
    final snapped = (deg / 15).round() * 15.0;
    if ((deg - snapped).abs() < 3.5) deg = snapped;
    widget.onLayerChanged(layer.copyWith(rotation: deg));
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final selected = _selected;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth - 32;
        final maxH = constraints.maxHeight - 32;
        final cardW = math.min(maxW, maxH * _aspect).clamp(120.0, 900.0);
        final cardH = cardW / _aspect;
        return Stack(
          children: [
            const Positioned.fill(
              child: ColoredBox(color: ShowcardTokens.canvasDeep),
            ),
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _transform,
                minScale: 0.5,
                maxScale: 3,
                boundaryMargin: const EdgeInsets.all(120),
                panEnabled: true,
                scaleEnabled: true,
                onInteractionEnd: (_) {
                  final scale = _transform.value.getMaxScaleOnAxis();
                  if ((scale - _zoom).abs() > 0.01) {
                    setState(() => _zoom = scale);
                  }
                },
                child: Center(
                  child: SizedBox(
                    key: _cardKey,
                    width: cardW,
                    height: cardH,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        RepaintBoundary(
                          key: widget.captureKey,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                widget.design.cornerRadius ?? 18,
                              ),
                              boxShadow: widget.previewMode
                                  ? ShowcardTokens.shadowCard
                                  : ShowcardTokens.shadowFloating,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                widget.design.cornerRadius ?? 18,
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  TemplatePreview(
                                    template: widget.template,
                                    media: widget.media,
                                    design: widget.design,
                                    title: widget.title,
                                    subtitle: widget.subtitle,
                                    lines: widget.lines,
                                    radius: 0,
                                    aspectRatioOverride: _aspect,
                                    exportQuality: widget.exportQuality,
                                    vinylTurns: widget.vinylTurns,
                                    audioBands: widget.audioBands,
                                    audioLive: widget.audioLive,
                                    audioUnavailable: widget.audioUnavailable,
                                    audioPlaying: widget.audioPlaying,
                                    audioPosition: widget.audioPosition,
                                    audioProgress: widget.audioProgress,
                                    timedLyrics: widget.timedLyrics,
                                    liveTimedLyrics: widget.liveTimedLyrics,
                                  ),
                                  Positioned.fill(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: widget.previewMode
                                          ? null
                                          : () => widget.onSelect(null),
                                    ),
                                  ),
                                  for (final layer in widget.layers)
                                    if (layer.visible)
                                      Positioned(
                                        left: layer.x * cardW,
                                        top: layer.y * cardH,
                                        child: _LayerHitBox(
                                          key: ValueKey('layer-${layer.id}'),
                                          layer: layer,
                                          canvasWidth: cardW,
                                          canvasHeight: cardH,
                                          selected:
                                              layer.id ==
                                              widget.selectedLayerId,
                                          interactive: !widget.previewMode,
                                          media: widget.media,
                                          onTap: () =>
                                              widget.onSelect(layer.id),
                                          onPanUpdate: (details) => _move(
                                            layer,
                                            details,
                                            cardW,
                                            cardH,
                                          ),
                                          onPanEnd: (_) => _clearGuides(),
                                        ),
                                      ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (!widget.previewMode && _guideX != null)
                          Positioned(
                            left: _guideX! * cardW - 0.5,
                            top: -12,
                            bottom: -12,
                            child: Container(
                              width: 1,
                              color: accent.withValues(alpha: 0.85),
                            ),
                          ),
                        if (!widget.previewMode && _guideY != null)
                          Positioned(
                            top: _guideY! * cardH - 0.5,
                            left: -12,
                            right: -12,
                            child: Container(
                              height: 1,
                              color: accent.withValues(alpha: 0.85),
                            ),
                          ),
                        if (!widget.previewMode &&
                            selected != null &&
                            selected.visible)
                          _SelectionOverlay(
                            layer: selected,
                            canvasWidth: cardW,
                            canvasHeight: cardH,
                            accent: accent,
                            onResize: (delta) {
                              widget.onLayerChanged(
                                selected.copyWith(
                                  width: selected.width + delta.dx / cardW,
                                  height: selected.height + delta.dy / cardH,
                                ),
                              );
                            },
                            onRotate: (global) =>
                                _rotate(selected, global, cardW, cardH),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!widget.previewMode)
              Positioned(
                right: 12,
                bottom: 12,
                child: _ZoomBar(
                  zoom: _zoom,
                  onZoomIn: () => _setZoom(_zoom + 0.25),
                  onZoomOut: () => _setZoom(_zoom - 0.25),
                  onReset: _resetZoom,
                ),
              ),
            if (widget.previewMode)
              Positioned(
                left: 0,
                right: 0,
                top: 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ShowcardTokens.canvasDeep.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ShowcardTokens.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.visibility_rounded, size: 14, color: accent),
                        const SizedBox(width: 6),
                        Text(
                          'PREVIEW',
                          style: ShowcardType.eyebrow.copyWith(
                            color: ShowcardTokens.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LayerHitBox extends StatelessWidget {
  const _LayerHitBox({
    required this.layer,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.selected,
    required this.interactive,
    required this.media,
    required this.onTap,
    required this.onPanUpdate,
    required this.onPanEnd,
    super.key,
  });

  final CanvasLayer layer;
  final double canvasWidth;
  final double canvasHeight;
  final bool selected;
  final bool interactive;
  final MediaItem? media;
  final VoidCallback onTap;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback onPanEnd;

  @override
  Widget build(BuildContext context) {
    final view = CanvasLayerView(
      layer: layer,
      canvasWidth: canvasWidth,
      canvasHeight: canvasHeight,
      fallbackArtworkUrl: media?.artworkUrl,
      fallbackLabel: media?.title,
    );
    if (!interactive) return view;
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        _EagerPanGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<_EagerPanGestureRecognizer>(
              _EagerPanGestureRecognizer.new,
              (instance) {
                instance.onStart = (_) => onTap();
                instance.onUpdate = layer.locked ? null : onPanUpdate;
                instance.onEnd = layer.locked ? null : onPanEnd;
              },
            ),
      },
      child: view,
    );
  }
}

class _EagerPanGestureRecognizer extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _SelectionOverlay extends StatelessWidget {
  const _SelectionOverlay({
    required this.layer,
    required this.canvasWidth,
    required this.canvasHeight,
    required this.accent,
    required this.onResize,
    required this.onRotate,
  });

  final CanvasLayer layer;
  final double canvasWidth;
  final double canvasHeight;
  final Color accent;
  final ValueChanged<Offset> onResize;
  final ValueChanged<Offset> onRotate;

  @override
  Widget build(BuildContext context) {
    final w = layer.width * canvasWidth;
    final h = layer.height * canvasHeight;
    return Positioned(
      left: layer.x * canvasWidth,
      top: layer.y * canvasHeight,
      child: IgnorePointer(
        ignoring: layer.locked,
        child: Transform.rotate(
          angle: layer.rotation * math.pi / 180,
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: accent, width: 1.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -34,
                  left: w / 2 - 12,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (details) => onRotate(details.globalPosition),
                    child: Tooltip(
                      message: 'Rotate',
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: ShowcardTokens.canvasDeep,
                          shape: BoxShape.circle,
                          border: Border.all(color: accent, width: 1.3),
                        ),
                        child: Icon(
                          Icons.rotate_right_rounded,
                          size: 14,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: -34,
                  left: w / 2 - 0.5,
                  height: 34,
                  child: IgnorePointer(
                    child: Container(
                      width: 1,
                      color: accent.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                _corner(left: -6, top: -6, icon: Icons.open_in_full_rounded),
                _corner(right: -6, top: -6, icon: Icons.open_in_full_rounded),
                Positioned(
                  right: -9,
                  bottom: -9,
                  child: GestureDetector(
                    onPanUpdate: (details) => onResize(details.delta),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(7),
                        boxShadow: ShowcardTokens.shadowSoft,
                      ),
                      child: Icon(
                        Icons.south_east_rounded,
                        size: 14,
                        color: ShowcardTokens.accentInk,
                      ),
                    ),
                  ),
                ),
                _corner(left: -6, bottom: -6, icon: Icons.south_west_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _corner({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required IconData icon,
  }) => Positioned(
    left: left,
    right: right,
    top: top,
    bottom: bottom,
    child: IgnorePointer(
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: ShowcardTokens.canvasDeep,
          border: Border.all(color: accent, width: 1.4),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    ),
  );
}

class _ZoomBar extends StatelessWidget {
  const _ZoomBar({
    required this.zoom,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });
  final double zoom;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ShowcardTokens.panel.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(ShowcardTokens.radiusSmall),
        border: Border.all(color: ShowcardTokens.line),
        boxShadow: ShowcardTokens.shadowSoft,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ZoomButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            onTap: onZoomOut,
          ),
          InkWell(
            onTap: onReset,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
              child: Text(
                '${(zoom * 100).round()}%',
                style: ShowcardType.mono.copyWith(
                  fontSize: 11,
                  color: ShowcardTokens.textSoft,
                ),
              ),
            ),
          ),
          _ZoomButton(
            icon: Icons.add_rounded,
            tooltip: 'Zoom in',
            onTap: onZoomIn,
          ),
        ],
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 17, color: ShowcardTokens.textSoft),
        ),
      ),
    );
  }
}
