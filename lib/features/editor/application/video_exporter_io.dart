import 'dart:io';

import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Uint8List> encodeCardMp4Platform({
  required List<Uint8List> frames,
  Uint8List? audio,
  required int width,
  required int height,
  required int framesPerSecond,
  required int durationSeconds,
}) async {
  if (frames.isEmpty) {
    throw StateError('MP4 export needs card frames.');
  }

  final root = await getTemporaryDirectory();
  final work = Directory(
    p.join(root.path, 'showcard_mp4_${DateTime.now().microsecondsSinceEpoch}'),
  );
  await work.create(recursive: true);
  final audioFile = audio == null
      ? null
      : File(
          p.join(work.path, 'preview.${_looksLikeM4a(audio) ? 'm4a' : 'mp3'}'),
        );
  final output = File(p.join(work.path, 'card.mp4'));
  if (audioFile != null) {
    await audioFile.writeAsBytes(audio!, flush: true);
  }
  for (var i = 0; i < frames.length; i++) {
    await File(p.join(work.path, 'frame_${i.toString().padLeft(5, '0')}.png'))
        .writeAsBytes(frames[i], flush: false);
  }

  try {
    return await _encodeMp4WithFfmpeg(
      audioPath: audioFile?.path,
      outputPath: output.path,
      width: width,
      framesPerSecond: framesPerSecond,
      durationSeconds: durationSeconds,
    );
  } finally {
    if (await work.exists()) {
      await work.delete(recursive: true);
    }
  }
}

Future<Uint8List> _encodeMp4WithFfmpeg({
  required String? audioPath,
  required String outputPath,
  required int width,
  required int framesPerSecond,
  required int durationSeconds,
}) async {
  final frameDirectory = File(outputPath).parent.path;
  final session = await FFmpegKit.executeWithArguments([
    '-y',
    '-loop',
    '1',
    '-framerate',
    '$framesPerSecond',
    '-start_number',
    '0',
    '-i',
    p.join(frameDirectory, 'frame_%05d.png'),
    if (audioPath != null) ...['-i', audioPath],
    '-t',
    '$durationSeconds',
    '-r',
    '$framesPerSecond',
    '-c:v',
    'libx264',
    '-vf',
    'scale=$width:-2:flags=lanczos',
    '-preset',
    'veryfast',
    '-crf',
    '16',
    '-tune',
    'animation',
    '-pix_fmt',
    'yuv420p',
    if (audioPath != null) ...['-c:a', 'aac', '-b:a', '160k'],
    '-movflags',
    '+faststart',
    outputPath,
  ]);
  final code = await session.getReturnCode();
  final output = File(outputPath);
  if (!ReturnCode.isSuccess(code) || !await output.exists()) {
    throw StateError('MP4 encoding failed: ${await session.getOutput() ?? ''}');
  }
  return output.readAsBytes();
}

bool _looksLikeM4a(Uint8List bytes) {
  if (bytes.length < 8) return false;
  return String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp';
}
