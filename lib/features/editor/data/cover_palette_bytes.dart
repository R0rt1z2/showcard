import 'dart:typed_data';

import 'cover_palette_bytes_io.dart'
    if (dart.library.js_interop) 'cover_palette_bytes_web.dart';

Future<Uint8List> readLocalCoverBytes(String path) =>
    readLocalCoverBytesPlatform(path);
