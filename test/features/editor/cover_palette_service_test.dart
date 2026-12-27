import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:showcard/features/editor/data/cover_palette_service.dart';

void main() {
  test('extracts cover-derived background and accent colors', () async {
    final image = img.Image(width: 8, height: 8);
    for (var y = 0; y < 8; y++) {
      for (var x = 0; x < 8; x++) {
        image.setPixelRgb(x, y, 210, 40, 50);
      }
    }
    final uri = 'data:image/png;base64,${base64Encode(img.encodePng(image))}';

    final palette = await const CoverPaletteService().fromReference(uri);

    expect(palette, isNotNull);
    expect((palette!.background >> 16) & 0xFF, greaterThan(60));
    expect((palette.accent >> 16) & 0xFF, greaterThan(150));
    expect((palette.accent >> 8) & 0xFF, lessThan(100));
  });
}
