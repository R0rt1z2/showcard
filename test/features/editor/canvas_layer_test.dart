import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/models/canvas_layer.dart';
import 'package:showcard/core/models/project.dart';

void main() {
  group('CanvasLayer', () {
    test('creates defaults for each layer type', () {
      final text = CanvasLayer.create(LayerType.text, id: 'a');
      expect(text.type, LayerType.text);
      expect(text.text, isNotEmpty);
      expect(text.fontWeight, 800);

      final image = CanvasLayer.create(LayerType.image, id: 'b');
      expect(image.type, LayerType.image);
      expect(image.url, isEmpty);

      final shape = CanvasLayer.create(LayerType.shape, id: 'c');
      expect(shape.type, LayerType.shape);
      expect(shape.shape, LayerShape.rectangle);
    });

    test('round-trips text, image and shape layers through JSON', () {
      final layers = [
        const CanvasLayer(
          id: 't1',
          type: LayerType.text,
          name: 'Headline',
          text: 'Midnight Echoes',
          x: 0.2,
          y: 0.3,
          width: 0.6,
          height: 0.2,
          rotation: -12,
          opacity: 0.9,
          fontSize: 0.11,
          fontWeight: 900,
          fontFamily: 'serif',
          letterSpacing: 2,
          lineHeight: 1.2,
          align: LayerTextAlign.center,
          color: 0xFFB8F36B,
          useGradient: true,
          gradientStart: 0xFF111111,
          gradientEnd: 0xFF222222,
          shadow: true,
          uppercase: true,
        ),
        const CanvasLayer(
          id: 'i1',
          type: LayerType.image,
          name: 'Cover',
          url: 'https://example.com/a.jpg',
          imageRadius: 0.08,
          rotation: 8,
        ),
        const CanvasLayer(
          id: 's1',
          type: LayerType.shape,
          name: 'Glow',
          shape: LayerShape.gradient,
          gradientStart: 0xFFFF0000,
          gradientEnd: 0xFF0000FF,
          locked: true,
          visible: false,
        ),
      ];
      final document = ProjectDocument(
        templateId: 'minimal',
        canvas: {'layers': encodeCanvasLayers(layers)},
      );
      final restored = ProjectDocument.fromJson(document.toJson());
      final read = readCanvasLayers(restored);
      expect(read, hasLength(3));
      expect(read[0].toJson(), layers[0].toJson());
      expect(read[1].toJson(), layers[1].toJson());
      expect(read[2].toJson(), layers[2].toJson());
      expect(read[0].useGradient, isTrue);
      expect(read[0].align, LayerTextAlign.center);
      expect(read[2].locked, isTrue);
      expect(read[2].visible, isFalse);
    });

    test('copyWith clamps values to safe ranges', () {
      final layer = CanvasLayer.create(LayerType.text, id: 'x');
      final clamped = layer.copyWith(
        x: 9,
        y: -9,
        width: 99,
        height: 0.0001,
        opacity: 5,
        fontSize: 9,
        letterSpacing: 99,
        lineHeight: 0,
        imageRadius: 9,
        borderWidth: 999,
      );
      expect(clamped.x, 1.5);
      expect(clamped.y, -0.5);
      expect(clamped.width, 1.5);
      expect(clamped.height, CanvasLayer.minLayerSize);
      expect(clamped.opacity, 1.0);
      expect(clamped.fontSize, CanvasLayer.maxFontSize);
      expect(clamped.letterSpacing, 20.0);
      expect(clamped.lineHeight, 0.8);
      expect(clamped.imageRadius, 0.5);
      expect(clamped.borderWidth, 20.0);
    });

    test('readCanvasLayers ignores broken data and keeps valid entries', () {
      final document = ProjectDocument(
        canvas: {
          'layers': [
            {
              'id': 'ok',
              'type': 'text',
              'name': 'Good',
              'x': 'bad',
              'opacity': 42,
            },
            'not a map',
            {'id': 'shape', 'type': 'shape', 'shape': 'unknown'},
          ],
        },
      );
      final layers = readCanvasLayers(document);
      expect(layers, hasLength(2));
      expect(layers[0].x, 0.12);
      expect(layers[0].opacity, 1.0);
      expect(layers[1].shape, LayerShape.rectangle);
      expect(
        readCanvasLayers(const ProjectDocument(canvas: {'layers': 'oops'})),
        isEmpty,
      );
    });
  });
}
