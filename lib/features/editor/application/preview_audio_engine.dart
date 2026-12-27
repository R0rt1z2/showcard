import 'dart:async';

class AudioVisualizationFrame {
  const AudioVisualizationFrame({required this.bands, required this.level});

  final List<double> bands;

  final double level;
}

class PreviewAudioException implements Exception {
  const PreviewAudioException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PreviewAudioUnavailableException extends PreviewAudioException {
  const PreviewAudioUnavailableException([
    super.message = 'No 30-second preview audio is available for this track.',
  ]);
}

abstract class PreviewAudioEngine {
  Future<void> init();

  Future<Duration> start(String url);

  void pause();
  void resume();
  Future<void> stop();
  Future<void> seek(Duration position);

  Duration get position;
  bool get isVoiceActive;

  Stream<AudioVisualizationFrame> get frames;

  Future<void> dispose();
}
