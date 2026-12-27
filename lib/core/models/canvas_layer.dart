import 'dart:convert';

import 'package:flutter/widgets.dart' show TextAlign;

import 'project.dart';

enum LayerType {
  text,
  image,
  shape;

  static LayerType fromName(String? value) => LayerType.values.firstWhere(
    (t) => t.name == value,
    orElse: () => LayerType.text,
  );
}

enum LayerShape {
  rectangle,
  circle,
  pill,
  line,
  gradient;

  static LayerShape fromName(String? value) => LayerShape.values.firstWhere(
    (s) => s.name == value,
    orElse: () => LayerShape.rectangle,
  );
}

enum LayerTextAlign {
  left,
  center,
  right;

  static LayerTextAlign fromName(String? value) => LayerTextAlign.values
      .firstWhere((a) => a.name == value, orElse: () => LayerTextAlign.left);

  TextAlign get textAlign => switch (this) {
    LayerTextAlign.left => TextAlign.left,
    LayerTextAlign.center => TextAlign.center,
    LayerTextAlign.right => TextAlign.right,
  };
}

class CanvasLayer {
  const CanvasLayer({
    required this.id,
    required this.type,
    required this.name,
    this.x = 0.12,
    this.y = 0.12,
    this.width = 0.5,
    this.height = 0.14,
    this.rotation = 0,
    this.opacity = 1,
    this.locked = false,
    this.visible = true,
    this.text = '',
    this.fontSize = 0.075,
    this.fontWeight = 700,
    this.fontFamily = 'sans',
    this.letterSpacing = 0,
    this.lineHeight = 1.1,
    this.align = LayerTextAlign.left,
    this.color = 0xFFFFFFFF,
    this.useGradient = false,
    this.gradientStart = 0xFFFF7D6E,
    this.gradientEnd = 0xFF7C97FF,
    this.shadow = false,
    this.uppercase = false,
    this.url = '',
    this.imageRadius = 0.03,
    this.shape = LayerShape.rectangle,
    this.fillColor = 0x22FFFFFF,
    this.borderColor = 0x00000000,
    this.borderWidth = 0,
  });

  final String id;
  final LayerType type;
  final String name;

  final double x;
  final double y;

  final double width;
  final double height;

  final double rotation;
  final double opacity;
  final bool locked;
  final bool visible;

  final String text;
  final double fontSize;
  final int fontWeight;
  final String fontFamily;
  final double letterSpacing;
  final double lineHeight;
  final LayerTextAlign align;
  final int color;
  final bool useGradient;
  final int gradientStart;
  final int gradientEnd;
  final bool shadow;
  final bool uppercase;

  final String url;
  final double imageRadius;

  final LayerShape shape;
  final int fillColor;
  final int borderColor;
  final double borderWidth;

  static const minFontSize = 0.025;
  static const maxFontSize = 0.26;
  static const minLayerSize = 0.04;
  static const maxLayerSize = 1.0;

  String get label => name.trim().isEmpty ? defaultName(type) : name;

  static String defaultName(LayerType type) => switch (type) {
    LayerType.text => 'Text layer',
    LayerType.image => 'Image layer',
    LayerType.shape => 'Shape layer',
  };

  factory CanvasLayer.create(
    LayerType type, {
    required String id,
    int index = 0,
  }) {
    return switch (type) {
      LayerType.text => CanvasLayer(
        id: id,
        type: type,
        name: 'Text ${index + 1}',
        x: 0.12,
        y: 0.38,
        width: 0.76,
        height: 0.18,
        text: 'Your text here',
        fontSize: 0.09,
        fontWeight: 800,
      ),
      LayerType.image => CanvasLayer(
        id: id,
        type: type,
        name: 'Image ${index + 1}',
        x: 0.24,
        y: 0.2,
        width: 0.52,
        height: 0.4,
        imageRadius: 0.04,
      ),
      LayerType.shape => CanvasLayer(
        id: id,
        type: type,
        name: 'Shape ${index + 1}',
        x: 0.2,
        y: 0.44,
        width: 0.6,
        height: 0.2,
        shape: LayerShape.rectangle,
        fillColor: 0x33FFFFFF,
      ),
    };
  }

  CanvasLayer copyWith({
    String? id,
    LayerType? type,
    String? name,
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
    double? opacity,
    bool? locked,
    bool? visible,
    String? text,
    double? fontSize,
    int? fontWeight,
    String? fontFamily,
    double? letterSpacing,
    double? lineHeight,
    LayerTextAlign? align,
    int? color,
    bool? useGradient,
    int? gradientStart,
    int? gradientEnd,
    bool? shadow,
    bool? uppercase,
    String? url,
    double? imageRadius,
    LayerShape? shape,
    int? fillColor,
    int? borderColor,
    double? borderWidth,
  }) => CanvasLayer(
    id: id ?? this.id,
    type: type ?? this.type,
    name: name ?? this.name,
    x: (x ?? this.x).clamp(-0.5, 1.5),
    y: (y ?? this.y).clamp(-0.5, 1.5),
    width: (width ?? this.width).clamp(minLayerSize, 1.5),
    height: (height ?? this.height).clamp(minLayerSize, 1.5),
    rotation: rotation ?? this.rotation,
    opacity: (opacity ?? this.opacity).clamp(0.0, 1.0),
    locked: locked ?? this.locked,
    visible: visible ?? this.visible,
    text: text ?? this.text,
    fontSize: (fontSize ?? this.fontSize).clamp(minFontSize, maxFontSize),
    fontWeight: (fontWeight ?? this.fontWeight).clamp(100, 900),
    fontFamily: fontFamily ?? this.fontFamily,
    letterSpacing: (letterSpacing ?? this.letterSpacing).clamp(-5.0, 20.0),
    lineHeight: (lineHeight ?? this.lineHeight).clamp(0.8, 2.2),
    align: align ?? this.align,
    color: color ?? this.color,
    useGradient: useGradient ?? this.useGradient,
    gradientStart: gradientStart ?? this.gradientStart,
    gradientEnd: gradientEnd ?? this.gradientEnd,
    shadow: shadow ?? this.shadow,
    uppercase: uppercase ?? this.uppercase,
    url: url ?? this.url,
    imageRadius: (imageRadius ?? this.imageRadius).clamp(0.0, 0.5),
    shape: shape ?? this.shape,
    fillColor: fillColor ?? this.fillColor,
    borderColor: borderColor ?? this.borderColor,
    borderWidth: (borderWidth ?? this.borderWidth).clamp(0.0, 20.0),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'name': name,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'opacity': opacity,
    'locked': locked,
    'visible': visible,
    if (type == LayerType.text) ...{
      'text': text,
      'fontSize': fontSize,
      'fontWeight': fontWeight,
      'fontFamily': fontFamily,
      'letterSpacing': letterSpacing,
      'lineHeight': lineHeight,
      'align': align.name,
      'color': color,
      'useGradient': useGradient,
      'gradientStart': gradientStart,
      'gradientEnd': gradientEnd,
      'shadow': shadow,
      'uppercase': uppercase,
    },
    if (type == LayerType.image) ...{'url': url, 'imageRadius': imageRadius},
    if (type == LayerType.shape) ...{
      'shape': shape.name,
      'fillColor': fillColor,
      'borderColor': borderColor,
      'borderWidth': borderWidth,
    },
  };

  factory CanvasLayer.fromJson(Map<String, dynamic> json) {
    double numOf(String key, double fallback, [double? min, double? max]) {
      final value = json[key];
      if (value is! num || value.isNaN) return fallback;
      final d = value.toDouble();
      return d.clamp(min ?? -1e9, max ?? 1e9);
    }

    int intOf(String key, int fallback, [int? min, int? max]) {
      final value = json[key];
      if (value is! int) return fallback;
      return value.clamp(min ?? -0x7FFFFFFF, max ?? 0x7FFFFFFF);
    }

    int colorOf(String key, int fallback) =>
        intOf(key, fallback, 0, 0xFFFFFFFF);

    final type = LayerType.fromName(
      json['type'] is String ? json['type'] as String : null,
    );
    return CanvasLayer(
      id: json['id'] is String && (json['id'] as String).isNotEmpty
          ? json['id'] as String
          : 'layer_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      name: json['name'] is String ? json['name'] as String : defaultName(type),
      x: numOf('x', 0.12, -0.5, 1.5),
      y: numOf('y', 0.12, -0.5, 1.5),
      width: numOf('width', 0.5, minLayerSize, 1.5),
      height: numOf('height', 0.14, minLayerSize, 1.5),
      rotation: numOf('rotation', 0, -360, 360),
      opacity: numOf('opacity', 1, 0, 1),
      locked: json['locked'] is bool ? json['locked'] as bool : false,
      visible: json['visible'] is bool ? json['visible'] as bool : true,
      text: json['text'] is String ? json['text'] as String : '',
      fontSize: numOf('fontSize', 0.075, minFontSize, maxFontSize),
      fontWeight: intOf('fontWeight', 700, 100, 900),
      fontFamily: json['fontFamily'] is String
          ? json['fontFamily'] as String
          : 'sans',
      letterSpacing: numOf('letterSpacing', 0, -5, 20),
      lineHeight: numOf('lineHeight', 1.1, 0.8, 2.2),
      align: LayerTextAlign.fromName(
        json['align'] is String ? json['align'] as String : null,
      ),
      color: colorOf('color', 0xFFFFFFFF),
      useGradient: json['useGradient'] is bool
          ? json['useGradient'] as bool
          : false,
      gradientStart: colorOf('gradientStart', 0xFFFF7D6E),
      gradientEnd: colorOf('gradientEnd', 0xFF8FD9FF),
      shadow: json['shadow'] is bool ? json['shadow'] as bool : false,
      uppercase: json['uppercase'] is bool ? json['uppercase'] as bool : false,
      url: json['url'] is String ? json['url'] as String : '',
      imageRadius: numOf('imageRadius', 0.03, 0, 0.5),
      shape: LayerShape.fromName(
        json['shape'] is String ? json['shape'] as String : null,
      ),
      fillColor: colorOf('fillColor', 0x22FFFFFF),
      borderColor: colorOf('borderColor', 0x00000000),
      borderWidth: numOf('borderWidth', 0, 0, 20),
    );
  }
}

List<CanvasLayer> readCanvasLayers(ProjectDocument document) {
  final raw = document.canvas['layers'];
  if (raw is! List) return const [];
  final layers = <CanvasLayer>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    try {
      layers.add(CanvasLayer.fromJson(Map<String, dynamic>.from(entry)));
    } catch (_) {}
  }
  return layers;
}

List<Map<String, dynamic>> encodeCanvasLayers(List<CanvasLayer> layers) => [
  for (final layer in layers) layer.toJson(),
];

String debugLayers(List<CanvasLayer> layers) =>
    const JsonEncoder.withIndent(' ').convert(encodeCanvasLayers(layers));
