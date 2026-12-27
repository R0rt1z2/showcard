import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image/image.dart' as img;

import '../../../shared/widgets/image_ref.dart';
import 'cover_palette_bytes.dart';

class CoverPalette {
  const CoverPalette({required this.background, required this.accent});

  final int background;
  final int accent;
}

class CoverPaletteService {
  const CoverPaletteService({this._dio});

  final Dio? _dio;

  Future<CoverPalette?> fromReference(String? reference) async {
    final value = reference?.trim() ?? '';
    if (value.isEmpty) return null;
    try {
      final bytes = await _bytes(value);
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final buckets = <int, int>{};
      for (var y = 0; y < decoded.height; y += 4) {
        for (var x = 0; x < decoded.width; x += 4) {
          final pixel = decoded.getPixel(x, y);
          final r = pixel.r.toInt();
          final g = pixel.g.toInt();
          final b = pixel.b.toInt();
          final brightness = (r + g + b) / 3;
          if (brightness < 10 || brightness > 250) continue;
          final key = ((r ~/ 32) << 16) | ((g ~/ 32) << 8) | (b ~/ 32);
          buckets[key] = (buckets[key] ?? 0) + 1;
        }
      }
      if (buckets.isEmpty) return null;
      final ranked = buckets.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final dominant = _color(ranked.first.key);
      final accent = ranked
          .map((entry) => _color(entry.key))
          .reduce((a, b) => _saturation(b) > _saturation(a) ? b : a);
      return CoverPalette(background: _darken(dominant, 0.62), accent: accent);
    } catch (_) {
      return null;
    }
  }

  Future<Uint8List> _bytes(String value) async {
    if (isDataImageRef(value)) {
      final comma = value.indexOf(',');
      if (comma < 0) throw const FormatException('Invalid image data URI');
      return Uint8List.fromList(base64.decode(value.substring(comma + 1)));
    }
    if (isRemoteImageUrl(value)) {
      final response = await (_dio ?? Dio()).get<List<int>>(
        value,
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const []);
    }
    return readLocalCoverBytes(value);
  }

  static int _color(int key) {
    final r = (((key >> 16) & 0xFF) * 32 + 16).clamp(0, 255);
    final g = (((key >> 8) & 0xFF) * 32 + 16).clamp(0, 255);
    final b = ((key & 0xFF) * 32 + 16).clamp(0, 255);
    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }

  static int _darken(int color, double amount) {
    final r = ((color >> 16) & 0xFF) * amount;
    final g = ((color >> 8) & 0xFF) * amount;
    final b = (color & 0xFF) * amount;
    return 0xFF000000 | (r.round() << 16) | (g.round() << 8) | b.round();
  }

  static double _saturation(int color) {
    final values = [(color >> 16) & 0xFF, (color >> 8) & 0xFF, color & 0xFF];
    return (values.reduce((a, b) => a > b ? a : b) -
            values.reduce((a, b) => a < b ? a : b))
        .toDouble();
  }
}
