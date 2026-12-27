import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/features/editor/application/preview_audio_controller.dart';
import 'package:showcard/features/editor/application/preview_audio_engine.dart';

class _FakePreviewAudioEngine implements PreviewAudioEngine {
  final StreamController<AudioVisualizationFrame> _frames =
      StreamController<AudioVisualizationFrame>.broadcast();

  final List<String> startedUrls = [];
  bool initialized = false;
  bool disposed = false;
  bool active = true;
  bool paused = false;
  int pauseCount = 0;
  int resumeCount = 0;
  int stopCount = 0;
  Duration head = Duration.zero;
  Duration length = const Duration(seconds: 30);
  Duration? lastSeek;
  Object? startError;

  @override
  Stream<AudioVisualizationFrame> get frames => _frames.stream;

  @override
  Future<void> init() async {
    initialized = true;
  }

  @override
  Future<Duration> start(String url) async {
    final error = startError;
    if (error != null) throw error;
    startedUrls.add(url);
    active = true;
    head = Duration.zero;
    return length;
  }

  @override
  void pause() {
    paused = true;
    pauseCount++;
  }

  @override
  void resume() {
    paused = false;
    resumeCount++;
  }

  @override
  Future<void> stop() async {
    active = false;
    stopCount++;
  }

  @override
  Future<void> seek(Duration target) async {
    head = target;
    lastSeek = target;
  }

  @override
  Duration get position => head;

  @override
  bool get isVoiceActive => active;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _frames.close();
  }

  void emit(AudioVisualizationFrame frame) => _frames.add(frame);
}

PreviewAudioController _controller(
  _FakePreviewAudioEngine engine, {
  Future<String?> Function()? resolve,
}) {
  final controller = PreviewAudioController(
    engine: engine,
    resolvePreviewUrl: resolve,
    tickInterval: const Duration(hours: 1),
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  group('PreviewAudioController', () {
    test('reports an honest fallback when no preview URL exists', () async {
      final engine = _FakePreviewAudioEngine();
      final controller = _controller(engine, resolve: () async => null);

      await controller.start();

      expect(controller.state.status, PreviewAudioStatus.unavailable);
      expect(controller.state.message, contains('No 30-second preview'));
      expect(controller.state.spectrumLive, isFalse);
      expect(engine.initialized, isFalse);
      expect(engine.startedUrls, isEmpty);
    });

    test('lazily initializes the engine, plays and streams real FFT', () async {
      final engine = _FakePreviewAudioEngine();
      final controller = _controller(
        engine,
        resolve: () async => 'https://audio.example/clip.m4a',
      );
      expect(engine.initialized, isFalse);

      await controller.start();

      expect(engine.initialized, isTrue);
      expect(engine.startedUrls, ['https://audio.example/clip.m4a']);
      expect(controller.state.status, PreviewAudioStatus.playing);
      expect(controller.state.duration, const Duration(seconds: 30));
      expect(controller.state.spectrumLive, isFalse);

      engine.head = const Duration(seconds: 5);
      engine.emit(
        AudioVisualizationFrame(
          bands: List<double>.filled(PreviewAudioController.bandCount, 0.5),
          level: 0.5,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      controller.tickNow();

      expect(controller.state.position, const Duration(seconds: 5));
      expect(controller.state.progress, closeTo(1 / 6, 0.001));
      expect(controller.state.spectrumLive, isTrue);
      expect(controller.state.level, closeTo(0.5, 0.001));
      expect(controller.state.bands, everyElement(closeTo(0.5, 0.001)));
    });

    test('pauses, resumes, seeks and completes cleanly', () async {
      final engine = _FakePreviewAudioEngine();
      final controller = _controller(
        engine,
        resolve: () async => 'https://audio.example/clip.m4a',
      );
      await controller.start();

      await controller.toggle();
      expect(controller.state.status, PreviewAudioStatus.paused);
      expect(engine.pauseCount, 1);
      expect(controller.state.bands, everyElement(0));

      await controller.toggle();
      expect(controller.state.status, PreviewAudioStatus.playing);
      expect(engine.resumeCount, 1);

      await controller.seek(const Duration(seconds: 12));
      expect(engine.lastSeek, const Duration(seconds: 12));
      expect(controller.state.position, const Duration(seconds: 12));

      await controller.seek(const Duration(minutes: 2));
      expect(engine.lastSeek, const Duration(seconds: 30));

      engine.active = false;
      controller.tickNow();
      expect(controller.state.status, PreviewAudioStatus.completed);
      expect(controller.state.position, Duration.zero);
      expect(controller.state.bands, everyElement(0));

      await controller.stop();
      expect(controller.state.status, PreviewAudioStatus.idle);
      expect(engine.stopCount, greaterThan(0));
    });

    test(
      'surfaces load failures without pretending audio is playing',
      () async {
        final engine = _FakePreviewAudioEngine()
          ..startError = const PreviewAudioException('Clip could not load.');
        final controller = _controller(
          engine,
          resolve: () async => 'https://audio.example/broken.m4a',
        );

        await controller.start();

        expect(controller.state.status, PreviewAudioStatus.error);
        expect(controller.state.message, 'Clip could not load.');
        expect(controller.state.isPlaying, isFalse);
      },
    );
  });
}
