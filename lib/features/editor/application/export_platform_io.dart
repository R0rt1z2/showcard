import 'dart:typed_data';

export 'dart:io' show Directory, File, Platform;

void downloadBytes({
  required Uint8List bytes,
  required String name,
  required String mimeType,
}) {
  throw UnsupportedError(
    'Browser downloads are not available on this platform.',
  );
}
