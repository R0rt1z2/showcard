import 'dart:typed_data';
import 'dart:convert';

Future<String> storePickedImage(Uint8List bytes, {String? extension}) async {
  final ext = (extension ?? 'jpg').toLowerCase();
  final mime = switch (ext) {
    'png' => 'png',
    'webp' => 'webp',
    'gif' => 'gif',
    'bmp' => 'bmp',
    _ => 'jpeg',
  };
  return 'data:image/$mime;base64,${base64Encode(bytes)}';
}
