import 'dart:typed_data';

import 'video_exporter_io.dart'
    if (dart.library.js_interop) 'video_exporter_web.dart';

Future<Uint8List> encodeCardMp4({
  required List<Uint8List> frames,
  Uint8List? audio,
  required int width,
  required int height,
  required int framesPerSecond,
  required int durationSeconds,
}) => encodeCardMp4Platform(
  frames: frames,
  audio: audio,
  width: width,
  height: height,
  framesPerSecond: framesPerSecond,
  durationSeconds: durationSeconds,
);
