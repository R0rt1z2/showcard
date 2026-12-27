import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/models/app_settings.dart';
import 'export_platform_io.dart'
    if (dart.library.js_interop) 'export_platform_web.dart';
import 'video_exporter.dart';

final exportServiceProvider = Provider<ExportService>((ref) => ExportService());

class ExportResult {
  const ExportResult({
    required this.file,
    required this.width,
    required this.height,
    required this.format,
  });

  final File file;
  final int width;
  final int height;
  final ExportFormat format;
}

typedef ExportFrameDriver = Future<void> Function(double rotationProgress);

class _RenderedCard {
  const _RenderedCard(this.bytes, this.width, this.height);
  final Uint8List bytes;
  final int width;
  final int height;
}

class ExportService {
  ExportService({
    Future<Directory> Function()? directoryProvider,
    this.isAndroid,
    this.isDesktop,
  }) : _directoryProvider = directoryProvider ?? _defaultDirectory;

  final Future<Directory> Function() _directoryProvider;
  final bool? isAndroid;
  final bool? isDesktop;

  static const _channel = MethodChannel('showcard/export');

  static const referenceWidth = 380.0;
  static const videoDurationSeconds = 30;
  static const videoFramesPerSecond = 20;
  static const rotationDurationMilliseconds = 1800;
  static const videoFrameCount =
      videoFramesPerSecond * rotationDurationMilliseconds ~/ 1000;
  static const videoOutputFrameCount =
      videoDurationSeconds * videoFramesPerSecond;

  bool get _android => isAndroid ?? Platform.isAndroid;
  bool get _desktop =>
      isDesktop ?? (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  static Future<Directory> _defaultDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'showcard_exports'));
  }

  static String mimeTypeFor(ExportFormat format) => switch (format) {
    ExportFormat.png => 'image/png',
    ExportFormat.jpeg => 'image/jpeg',
    ExportFormat.mp4 => 'video/mp4',
  };

  static String fileNameFor(
    String baseName,
    ExportFormat format, {
    DateTime? now,
  }) {
    final rawSlug = baseName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final clean = rawSlug.isEmpty ? 'card' : rawSlug;
    final safe = clean.length > 32 ? clean.substring(0, 32) : clean;
    final stamp = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return 'showcard_${safe}_$stamp.${format.extension}';
  }

  Future<_RenderedCard> _render(
    GlobalKey boundaryKey, {
    required ExportFormat format,
  }) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('The card preview is not ready to export.');
    }
    const targetWidth = 2160;
    final pixelRatio = targetWidth / boundary.size.width;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final bytes = await _encode(image, format);
      return _RenderedCard(bytes, image.width, image.height);
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _encode(ui.Image image, ExportFormat format) async {
    if (format == ExportFormat.png) {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('The card image could not be encoded.');
      }
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) throw StateError('The card image could not be encoded.');
    final expected = image.width * image.height * 4;
    if (data.lengthInBytes < expected) {
      throw StateError('The card image could not be encoded.');
    }
    final raster = img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: data.buffer,
      bytesOffset: data.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return switch (format) {
      ExportFormat.jpeg => img.encodeJpg(raster, quality: 95),
      ExportFormat.png => throw StateError('PNG export is handled above.'),
      ExportFormat.mp4 => throw StateError('MP4 export is encoded as video.'),
    };
  }

  Future<_RenderedCard> _renderMp4(
    GlobalKey boundaryKey,
    ExportFrameDriver? frameDriver, {
    required String? audioUrl,
    required int frameCount,
    required int width,
    required int framesPerSecond,
  }) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('The card preview is not ready to export.');
    }
    Uint8List? audio;
    if (audioUrl != null && audioUrl.trim().isNotEmpty) {
      final response = await Dio().get<List<int>>(
        audioUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      audio = Uint8List.fromList(response.data ?? const []);
      if (audio.isEmpty) {
        throw StateError('The preview audio could not be downloaded.');
      }
    }

    final pixelRatio = width / boundary.size.width;
    final frames = <Uint8List>[];
    final captureCount = frameDriver == null ? 1 : frameCount;
    var outWidth = width;
    var outHeight = width;
    for (var i = 0; i < captureCount; i++) {
      if (frameDriver != null) await frameDriver(i / captureCount);
      await WidgetsBinding.instance.endOfFrame;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      try {
        outWidth = image.width;
        outHeight = image.height;
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) {
          throw StateError('A video frame could not be encoded.');
        }
        frames.add(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      } finally {
        image.dispose();
      }
    }

    final bytes = await encodeCardMp4(
      frames: frames,
      audio: audio,
      width: outWidth,
      height: outHeight,
      framesPerSecond: framesPerSecond,
      durationSeconds: videoDurationSeconds,
    );
    return _RenderedCard(bytes, outWidth, outHeight);
  }

  Future<ExportResult> exportBoundary(
    GlobalKey boundaryKey, {
    required String baseName,
    required ExportFormat format,
    ExportFrameDriver? frameDriver,
    String? audioUrl,
    bool includeAudio = true,
    int videoFrames = videoFrameCount,
    int videoWidth = 1080,
    int videoFps = videoFramesPerSecond,
  }) async {
    final rendered = format == ExportFormat.mp4
        ? await _renderMp4(
            boundaryKey,
            frameDriver,
            audioUrl: includeAudio ? audioUrl : null,
            frameCount: videoFrames,
            width: videoWidth,
            framesPerSecond: videoFps,
          )
        : await _render(boundaryKey, format: format);
    final file = await writeBytes(
      rendered.bytes,
      fileNameFor(baseName, format),
    );
    return ExportResult(
      file: file,
      width: rendered.width,
      height: rendered.height,
      format: format,
    );
  }

  Future<({String destination, int width, int height})?> exportToUser(
    GlobalKey boundaryKey, {
    required String baseName,
    required ExportFormat format,
    ExportFrameDriver? frameDriver,
    String? audioUrl,
    bool includeAudio = true,
    int videoFrames = videoFrameCount,
    int videoWidth = 1080,
    int videoFps = videoFramesPerSecond,
  }) async {
    final rendered = format == ExportFormat.mp4
        ? await _renderMp4(
            boundaryKey,
            frameDriver,
            audioUrl: includeAudio ? audioUrl : null,
            frameCount: videoFrames,
            width: videoWidth,
            framesPerSecond: videoFps,
          )
        : await _render(boundaryKey, format: format);
    final name = fileNameFor(baseName, format);

    if (kIsWeb) {
      downloadBytes(
        bytes: rendered.bytes,
        name: name,
        mimeType: mimeTypeFor(format),
      );
      return (
        destination: 'Downloads',
        width: rendered.width,
        height: rendered.height,
      );
    }

    if (_android) {
      try {
        final saved = await _channel.invokeMethod<String>('saveToGallery', {
          'bytes': rendered.bytes,
          'name': name,
          'mimeType': mimeTypeFor(format),
        });
        return (
          destination: 'Gallery (${saved ?? name})',
          width: rendered.width,
          height: rendered.height,
        );
      } on PlatformException catch (error) {
        if (error.code == 'permission_denied') {
          throw UnsupportedError(
            'Storage permission is needed to save the card to the gallery.',
          );
        }
      } on MissingPluginException {
        // Fall through to the next save target.
      }
    }

    if (_desktop) {
      final typeGroup = XTypeGroup(
        label: format.label,
        extensions: [format.extension],
      );
      final location = await getSaveLocation(
        suggestedName: name,
        acceptedTypeGroups: [typeGroup],
      );
      if (location == null) return null;
      var path = location.path;
      if (!path.toLowerCase().endsWith('.${format.extension}')) {
        path = '$path.${format.extension}';
      }
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(rendered.bytes, flush: true);
      return (
        destination: path,
        width: rendered.width,
        height: rendered.height,
      );
    }

    final file = await writeBytes(rendered.bytes, name);
    return (
      destination: file.path,
      width: rendered.width,
      height: rendered.height,
    );
  }

  Future<File> writeBytes(
    Uint8List bytes,
    String fileName, {
    Directory? directory,
  }) async {
    final dir = directory ?? await _directoryProvider();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
