import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

import '../application/preview_audio_engine.dart';

class SoloudPreviewAudioEngine implements PreviewAudioEngine {
  static const int bandCount = 16;
  static const Duration _frameInterval = Duration(milliseconds: 33);

  final StreamController<AudioVisualizationFrame> _frames =
      StreamController<AudioVisualizationFrame>.broadcast();

  AudioData? _audioData;
  Timer? _frameTimer;
  AudioSource? _source;
  SoundHandle? _handle;
  String? _loadedUrl;
  bool _ready = false;
  bool _visualizationEnabled = false;
  bool _framesClosed = false;

  SoLoud get _soloud => SoLoud.instance;

  @override
  Stream<AudioVisualizationFrame> get frames => _frames.stream;

  @override
  Future<void> init() async {
    if (_ready) return;
    try {
      final soloud = _soloud;
      if (!soloud.isInitialized) {
        await soloud.init();
      }
      _ready = true;
      try {
        soloud.setVisualizationEnabled(true);
        soloud.setFftSmoothing(0.55);
        _audioData = AudioData(GetSamplesKind.linear);
        _visualizationEnabled = true;
      } catch (_) {
        _disposeAudioData();
        _visualizationEnabled = false;
      }
    } catch (_) {
      _ready = false;
      throw const PreviewAudioException(
        'Preview audio could not start on this device.',
      );
    }
  }

  @override
  Future<Duration> start(String url) async {
    final soloud = _soloud;
    if (!_ready) {
      throw const PreviewAudioException('Preview audio is not ready yet.');
    }
    try {
      final reusable =
          _loadedUrl == url &&
          _source != null &&
          soloud.isValidAudioSource(_source!);
      if (!reusable) {
        await _releaseSource();
        final source = await soloud.loadUrl(url);
        _source = source;
        _loadedUrl = url;
      }
      await _stopVoice();
      final source = _source!;
      _handle = soloud.play(source, volume: 0.9);
      _startFramePolling();
      return soloud.getLength(source);
    } on PreviewAudioException {
      rethrow;
    } catch (_) {
      await _releaseSource();
      throw const PreviewAudioException(
        'The preview clip could not be loaded. Check your connection and try again.',
      );
    }
  }

  @override
  void pause() {
    final handle = _handle;
    if (handle == null || !_ready) return;
    try {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        _soloud.setPause(handle, true);
      }
    } catch (_) {}
    _stopFramePolling();
  }

  @override
  void resume() {
    final handle = _handle;
    if (handle == null || !_ready) return;
    try {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        _soloud.setPause(handle, false);
        _startFramePolling();
      }
    } catch (_) {}
  }

  @override
  Future<void> stop() async {
    _stopFramePolling();
    await _stopVoice();
  }

  @override
  Future<void> seek(Duration position) async {
    final handle = _handle;
    if (handle == null || !_ready) return;
    if (!_soloud.getIsValidVoiceHandle(handle)) return;
    _soloud.seek(handle, position);
  }

  @override
  Duration get position {
    final handle = _handle;
    if (handle == null || !_ready) return Duration.zero;
    try {
      if (!_soloud.getIsValidVoiceHandle(handle)) return Duration.zero;
      return _soloud.getPosition(handle);
    } catch (_) {
      return Duration.zero;
    }
  }

  @override
  bool get isVoiceActive {
    final handle = _handle;
    if (handle == null || !_ready) return false;
    try {
      return _soloud.getIsValidVoiceHandle(handle);
    } catch (_) {
      return false;
    }
  }

  void _startFramePolling() {
    if (!_visualizationEnabled || _audioData == null || _framesClosed) {
      return;
    }
    _frameTimer ??= Timer.periodic(_frameInterval, (_) => _pollFrame());
  }

  void _stopFramePolling() {
    _frameTimer?.cancel();
    _frameTimer = null;
  }

  void _pollFrame() {
    final audioData = _audioData;
    final handle = _handle;
    if (!_ready ||
        !_visualizationEnabled ||
        audioData == null ||
        handle == null ||
        _framesClosed) {
      return;
    }
    try {
      if (!_soloud.getIsValidVoiceHandle(handle)) {
        _stopFramePolling();
        return;
      }
      audioData.updateSamples();
      final data = audioData.getAudioData(alwaysReturnData: false);
      if (data.length < 2) return;
      final fftLength = math.min(256, data.length);
      final bands = _bandsFromFft(Float32List.sublistView(data, 0, fftLength));
      var sum = 0.0;
      for (final band in bands) {
        sum += band;
      }
      final level = bands.isEmpty
          ? 0.0
          : (sum / bands.length).clamp(0.0, 1.0).toDouble();
      _frames.add(AudioVisualizationFrame(bands: bands, level: level));
    } catch (_) {}
  }

  static List<double> _bandsFromFft(Float32List fft) {
    final bands = List<double>.filled(bandCount, 0);
    final usable = math.min(fft.length, 96);
    if (usable <= 1) return bands;
    for (var i = 0; i < bandCount; i++) {
      var start = (math.pow(usable, i / bandCount)).floor();
      var end = (math.pow(usable, (i + 1) / bandCount)).ceil();
      if (start < 0) start = 0;
      if (end <= start) end = start + 1;
      if (end > fft.length) end = fft.length;
      if (start >= end) continue;
      var peak = 0.0;
      var sum = 0.0;
      var count = 0;
      for (var j = start; j < end; j++) {
        final raw = fft[j];
        final value = raw.isFinite ? raw.clamp(0.0, 1.0).toDouble() : 0.0;
        if (value > peak) peak = value;
        sum += value;
        count++;
      }
      if (count == 0) continue;
      final mixed = (sum / count) * 0.55 + peak * 0.45;
      final lifted = math.pow(mixed.clamp(0.0, 1.0), 0.72).toDouble();
      bands[i] = lifted.clamp(0.0, 1.0);
    }
    return bands;
  }

  void _disposeAudioData() {
    final data = _audioData;
    _audioData = null;
    if (data == null) return;
    try {
      data.dispose();
    } catch (_) {}
  }

  Future<void> _stopVoice() async {
    _stopFramePolling();
    final handle = _handle;
    _handle = null;
    if (handle == null || !_ready) return;
    try {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        await _soloud.stop(handle);
      }
    } catch (_) {}
  }

  Future<void> _releaseSource() async {
    await _stopVoice();
    final source = _source;
    _source = null;
    _loadedUrl = null;
    if (source == null || !_ready) return;
    try {
      if (_soloud.isValidAudioSource(source)) {
        await _soloud.disposeSource(source);
      }
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    _stopFramePolling();
    await _releaseSource();
    _disposeAudioData();
    if (_ready) {
      try {
        if (_visualizationEnabled) {
          _soloud.setVisualizationEnabled(false);
        }
      } catch (_) {}
    }
    _visualizationEnabled = false;
    _ready = false;
    if (!_framesClosed) {
      _framesClosed = true;
      await _frames.close();
    }
  }
}
