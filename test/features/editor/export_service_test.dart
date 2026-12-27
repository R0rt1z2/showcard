import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:showcard/core/models/app_settings.dart';
import 'package:showcard/features/editor/application/export_service.dart';

void main() {
  test('offers PNG, JPG and MP4 export formats', () {
    expect(ExportFormat.values, const [
      ExportFormat.png,
      ExportFormat.jpeg,
      ExportFormat.mp4,
    ]);
    expect(ExportFormat.png.label, 'PNG');
    expect(ExportFormat.jpeg.label, 'JPG');
    expect(ExportFormat.mp4.label, 'MP4');
    expect(ExportFormat.fromName('gif'), ExportFormat.png);
    expect(ExportFormat.fromName('mp4'), ExportFormat.mp4);
  });

  test('captures one seamless vinyl revolution instead of 360 frames', () {
    expect(ExportService.rotationDurationMilliseconds, 1800);
    expect(ExportService.videoFramesPerSecond, 20);
    expect(ExportService.videoFrameCount, 36);
    expect(
      ExportService.videoFrameCount / ExportService.videoFramesPerSecond,
      1.8,
    );
    expect(ExportService.videoOutputFrameCount, 600);
    expect(
      ExportService.videoOutputFrameCount / ExportService.videoFramesPerSecond,
      ExportService.videoDurationSeconds,
    );
  });

  test('rotation progress ends one frame before a full turn', () {
    final progress = [
      for (var i = 0; i < ExportService.videoFrameCount; i++)
        i / ExportService.videoFrameCount,
    ];

    expect(progress.first, 0);
    expect(progress.last, closeTo(35 / 36, 0.000001));
    expect(
      1 - progress.last,
      closeTo(1 / ExportService.videoFrameCount, 0.000001),
    );
  });

  test('builds safe file names with the right extension', () {
    final date = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    expect(
      ExportService.fileNameFor(
        'The Matrix: Reloaded!',
        ExportFormat.png,
        now: date,
      ),
      'showcard_the-matrix-reloaded_1700000000000.png',
    );
    expect(
      ExportService.fileNameFor('!!!', ExportFormat.jpeg, now: date),
      'showcard_card_1700000000000.jpg',
    );
    expect(
      ExportService.fileNameFor('A song', ExportFormat.mp4, now: date),
      'showcard_a-song_1700000000000.mp4',
    );
  });

  test('writes bytes into the export directory', () async {
    final temp = await Directory.systemTemp.createTemp('showcard_export_test');
    addTearDown(() => temp.delete(recursive: true));
    final service = ExportService(directoryProvider: () async => temp);
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final file = await service.writeBytes(bytes, 'card.png');
    expect(file.existsSync(), isTrue);
    expect(file.readAsBytesSync(), bytes);
    expect(file.parent.path, temp.path);
  });

  testWidgets('exports captured RepaintBoundary stills', (tester) async {
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: boundaryKey,
            child: Container(
              width: 380,
              height: 380,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFF7A7A), Color(0xFF7C8CFF)],
                ),
              ),
              child: const Center(child: Text('Showcard')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      boundaryKey.currentContext?.findRenderObject(),
      isA<RenderRepaintBoundary>(),
    );

    final temp = await tester.runAsync(
      () => Directory.systemTemp.createTemp('showcard_export_render_test'),
    );
    addTearDown(() async {
      if (temp != null) await temp.delete(recursive: true);
    });
    final service = ExportService(directoryProvider: () async => temp!);

    for (final format in const [ExportFormat.png, ExportFormat.jpeg]) {
      final result = await tester.runAsync(
        () => service.exportBoundary(
          boundaryKey,
          baseName: 'test card',
          format: format,
        ),
      );
      expect(result, isNotNull);
      expect(result!.format, format);
      expect(result.width, 2160);
      expect(result.height, 2160);
      final decoded = img.decodeImage(result.file.readAsBytesSync());
      expect(decoded, isNotNull);
      expect(decoded!.width, 2160);
      expect(decoded.height, 2160);
    }
  });
}
