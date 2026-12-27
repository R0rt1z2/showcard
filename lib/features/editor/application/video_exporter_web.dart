import 'dart:typed_data';

Future<Uint8List> encodeCardMp4Platform({
  required List<Uint8List> frames,
  Uint8List? audio,
  required int width,
  required int height,
  required int framesPerSecond,
  required int durationSeconds,
}) {
  throw UnsupportedError(
    'MP4 export is available on Android and Apple platforms. '
    'Use a still image on the web.',
  );
}
