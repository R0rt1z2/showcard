import 'package:flutter/material.dart';

import '../../../../core/models/canvas_layer.dart';
import '../../../../core/models/card_design.dart';
import '../../../../core/models/media_item.dart';
import '../../../../shared/widgets/artwork.dart';
import '../../../templates/domain/template_definition.dart';
import '../../../templates/presentation/template_preview.dart';

String layerFontFamily(String choice) => switch (choice) {
  'serif' => 'serif',
  'mono' => 'monospace',
  'condensed' => 'sans-serif-condensed',
  _ => 'sans-serif',
};

class CanvasLayerView extends StatelessWidget {
  const CanvasLayerView({
    required this.layer,
    required this.canvasWidth,
    required this.canvasHeight,
    this.fallbackArtworkUrl,
    this.fallbackLabel,
    super.key,
  });

  final CanvasLayer layer;
  final double canvasWidth;
  final double canvasHeight;
  final String? fallbackArtworkUrl;
  final String? fallbackLabel;

  @override
  Widget build(BuildContext context) {
    final w = layer.width * canvasWidth;
    final h = layer.height * canvasHeight;
    Widget child = switch (layer.type) {
      LayerType.text => _text(w, h),
      LayerType.image => _image(w, h),
      LayerType.shape => _shape(w, h),
    };
    child = Opacity(opacity: layer.opacity, child: child);
    if (layer.rotation != 0) {
      child = Transform.rotate(
        angle: layer.rotation * 3.1415926535897932 / 180,
        child: child,
      );
    }
    return SizedBox(width: w, height: h, child: child);
  }

  Widget _text(double w, double h) {
    final raw = layer.uppercase ? layer.text.toUpperCase() : layer.text;
    final align = layer.align;
    final alignment = switch (align) {
      LayerTextAlign.left => Alignment.topLeft,
      LayerTextAlign.center => Alignment.topCenter,
      LayerTextAlign.right => Alignment.topRight,
    };
    final style = TextStyle(
      color: layer.useGradient ? Colors.white : Color(layer.color),
      fontSize: layer.fontSize * canvasWidth,
      fontWeight:
          FontWeight.values[((layer.fontWeight ~/ 100) - 1).clamp(0, 8)],
      fontFamily: layerFontFamily(layer.fontFamily),
      fontFamilyFallback: const ['Roboto', 'Noto Sans', 'Arial'],
      letterSpacing: layer.letterSpacing * (canvasWidth / 300),
      height: layer.lineHeight,
      shadows: layer.shadow
          ? [
              Shadow(
                color: Colors.black.withValues(alpha: 0.65),
                blurRadius: 10 * canvasWidth / 300,
                offset: Offset(0, 2 * canvasWidth / 300),
              ),
            ]
          : null,
    );
    final text = Text(
      raw.isEmpty ? 'Text' : raw,
      textAlign: align.textAlign,
      overflow: TextOverflow.clip,
      style: style,
    );
    final coloured = layer.useGradient
        ? ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: [Color(layer.gradientStart), Color(layer.gradientEnd)],
            ).createShader(bounds),
            child: text,
          )
        : text;
    return ClipRect(
      child: Align(alignment: alignment, child: coloured),
    );
  }

  Widget _image(double w, double h) {
    final url = layer.url.trim().isNotEmpty
        ? layer.url.trim()
        : fallbackArtworkUrl;
    return Artwork(
      url: url,
      width: w,
      height: h,
      radius: layer.imageRadius * canvasWidth,
      fit: BoxFit.cover,
      fallbackLabel: fallbackLabel,
    );
  }

  Widget _shape(double w, double h) {
    final fill = Color(layer.fillColor);
    final border = layer.borderWidth > 0
        ? Border.all(color: Color(layer.borderColor), width: layer.borderWidth)
        : null;
    return switch (layer.shape) {
      LayerShape.circle => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: border,
        ),
      ),
      LayerShape.pill => Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: border,
        ),
      ),
      LayerShape.line => Center(
        child: Container(
          height:
              (layer.borderWidth > 0 ? layer.borderWidth : 2.5) *
              (canvasWidth / 300),
          decoration: BoxDecoration(
            color: Color(layer.borderColor) == const Color(0x00000000)
                ? fill
                : Color(layer.borderColor),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      LayerShape.gradient => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(layer.imageRadius * canvasWidth),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(layer.gradientStart), Color(layer.gradientEnd)],
          ),
        ),
      ),
      LayerShape.rectangle => Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(layer.imageRadius * canvasWidth),
          border: border,
        ),
      ),
    };
  }
}

class LayerComposition extends StatelessWidget {
  const LayerComposition({
    required this.template,
    required this.design,
    required this.layers,
    this.media,
    this.title,
    this.subtitle,
    this.lines,
    this.radius = 16,
    this.aspectRatioOverride,
    this.animate = false,
    this.vinylTurns,
    super.key,
  });

  final TemplateDefinition template;
  final CardDesign design;
  final List<CanvasLayer> layers;
  final MediaItem? media;
  final String? title;
  final String? subtitle;
  final List<String>? lines;
  final double radius;
  final double? aspectRatioOverride;
  final bool animate;
  final double? vinylTurns;

  @override
  Widget build(BuildContext context) {
    final aspect =
        aspectRatioOverride ?? design.aspectRatio ?? template.aspectRatio;
    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          return ClipRRect(
            borderRadius: BorderRadius.circular(design.cornerRadius ?? radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                TemplatePreview(
                  template: template,
                  media: media,
                  design: design,
                  title: title,
                  subtitle: subtitle,
                  lines: lines,
                  radius: 0,
                  aspectRatioOverride: aspect,
                  animate: animate,
                  vinylTurns: vinylTurns,
                ),
                for (final layer in layers)
                  if (layer.visible)
                    Positioned(
                      left: layer.x * w,
                      top: layer.y * h,
                      child: CanvasLayerView(
                        layer: layer,
                        canvasWidth: w,
                        canvasHeight: h,
                        fallbackArtworkUrl: media?.artworkUrl,
                        fallbackLabel: media?.title,
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
