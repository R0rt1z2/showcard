import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'preview_audio_engine.dart';

enum PreviewAudioStatus {
  idle,
  loading,
  playing,
  paused,
  completed,
  unavailable,
  error,
}

@immutable
class PreviewAudioState {
  const PreviewAudioState({
    this.status = PreviewAudioStatus.idle,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.bands = const [],
    this.level = 0,
    this.spectrumLive = false,
    this.previewUrl,
    this.message,
  });

  final PreviewAudioStatus status;
  final Duration position;
  final Duration duration;

  final List<double> bands;
  final double level;

  final bool spectrumLive;
  final String? previewUrl;
  final String? message;

  bool get isPlaying => status == PreviewAudioStatus.playing;
  bool get isLoading => status == PreviewAudioStatus.loading;
  bool get isPaused => status == PreviewAudioStatus.paused;
  bool get isCompleted => status == PreviewAudioStatus.completed;
  bool get isUnavailable => status == PreviewAudioStatus.unavailable;
  bool get hasError => status == PreviewAudioStatus.error;
  bool get canSeek => duration > Duration.zero && (isPlaying || isPaused);

  double get progress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  PreviewAudioState copyWith({
    PreviewAudioStatus? status,
    Duration? position,
    Duration? duration,
    List<double>? bands,
    double? level,
    bool? spectrumLive,
    String? previewUrl,
    String? message,
    bool clearMessage = false,
  }) => PreviewAudioState(
    status: status ?? this.status,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    bands: bands ?? this.bands,
    level: level ?? this.level,
    spectrumLive: spectrumLive ?? this.spectrumLive,
    previewUrl: previewUrl ?? this.previewUrl,
    message: clearMessage ? null : (message ?? this.message),
  );
}

class PreviewAudioController extends ChangeNotifier {
  PreviewAudioController({
    required this._engine,
    this._resolvePreviewUrl,
    this.tickInterval = const Duration(milliseconds: 50),
  });

  static const int bandCount = 16;

  final PreviewAudioEngine _engine;
  final Future<String?> Function()? _resolvePreviewUrl;
  final Duration tickInterval;

  PreviewAudioState _state = const PreviewAudioState();
  PreviewAudioState get state => _state;

  Future<String?> resolvePreviewUrl() => _ensurePreviewUrl();

  StreamSubscription<AudioVisualizationFrame>? _frameSub;
  Timer? _ticker;
  bool _busy = false;
  bool _disposed = false;
  String? _resolvedUrl;

  List<double> _bands = List<double>.filled(bandCount, 0);
  double _level = 0;
  bool _spectrumLive = false;
  DateTime? _lastFrameAt;

  Future<String?> _ensurePreviewUrl() async {
    final cached = _resolvedUrl;
    if (cached != null && cached.isNotEmpty) return cached;
    final resolver = _resolvePreviewUrl;
    if (resolver == null) return null;
    final value = (await resolver())?.trim();
    if (value != null && value.isNotEmpty) {
      _resolvedUrl = value;
      return value;
    }
    return null;
  }

  void _emit(PreviewAudioState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  Future<void> toggle() async {
    switch (_state.status) {
      case PreviewAudioStatus.playing:
        _pause();
      case PreviewAudioStatus.paused:
        _resume();
      case PreviewAudioStatus.loading:
        return;
      case PreviewAudioStatus.idle:
      case PreviewAudioStatus.completed:
      case PreviewAudioStatus.unavailable:
      case PreviewAudioStatus.error:
        await start();
    }
  }

  Future<void> start() async {
    if (_busy || _disposed) return;
    _busy = true;
    _bands = List<double>.filled(bandCount, 0);
    _level = 0;
    _spectrumLive = false;
    _lastFrameAt = null;
    _emit(
      PreviewAudioState(
        status: PreviewAudioStatus.loading,
        bands: List.unmodifiable(_bands),
        previewUrl: _resolvedUrl,
      ),
    );
    try {
      final url = await _ensurePreviewUrl();
      if (_disposed) return;
      if (url == null || url.isEmpty) {
        _emit(
          const PreviewAudioState(
            status: PreviewAudioStatus.unavailable,
            message: 'No 30-second preview audio is available for this track. The visualizer and synced lyrics stay still.',
          ),
        );
        return;
      }
      await _engine.init();
      if (_disposed) return;
      _listenToFrames();
      final duration = await _engine.start(url);
      if (_disposed) return;
      _emit(
        PreviewAudioState(
          status: PreviewAudioStatus.playing,
          duration: duration,
          bands: List.unmodifiable(_bands),
          previewUrl: url,
        ),
      );
      _startTicker();
    } on PreviewAudioUnavailableException catch (error) {
      _stopTicker();
      _emit(
        PreviewAudioState(
          status: PreviewAudioStatus.unavailable,
          message: error.message,
          previewUrl: _resolvedUrl,
        ),
      );
    } on PreviewAudioException catch (error) {
      _stopTicker();
      _emit(
        PreviewAudioState(
          status: PreviewAudioStatus.error,
          message: error.message,
          previewUrl: _resolvedUrl,
        ),
      );
    } catch (_) {
      _stopTicker();
      _emit(
        PreviewAudioState(
          status: PreviewAudioStatus.error,
          message: 'Preview audio could not play. Try again.',
          previewUrl: _resolvedUrl,
        ),
      );
    } finally {
      _busy = false;
    }
  }

  void _listenToFrames() {
    _frameSub ??= _engine.frames.listen(_onFrame, onError: (_) {});
  }

  void _onFrame(AudioVisualizationFrame frame) {
    if (_disposed || _state.status != PreviewAudioStatus.playing) return;
    _lastFrameAt = DateTime.now();
    _spectrumLive = true;
    if (frame.bands.length == bandCount) {
      _bands = frame.bands.map((v) => v.clamp(0.0, 1.0).toDouble()).toList();
    } else if (frame.bands.isNotEmpty) {
      _bands = _resample(frame.bands, bandCount);
    }
    _level = frame.level.clamp(0.0, 1.0).toDouble();
  }

  static List<double> _resample(List<double> source, int target) {
    final result = List<double>.filled(target, 0);
    for (var i = 0; i < target; i++) {
      final start = (i * source.length / target).floor();
      final end = math.max(
        start + 1,
        ((i + 1) * source.length / target).ceil(),
      );
      var peak = 0.0;
      for (var j = start; j < end && j < source.length; j++) {
        final v = source[j].isFinite ? source[j] : 0.0;
        if (v > peak) peak = v;
      }
      result[i] = peak.clamp(0.0, 1.0).toDouble();
    }
    return result;
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) => tickNow());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @visibleForTesting
  void tickNow() {
    if (_disposed || _state.status != PreviewAudioStatus.playing) return;
    if (!_engine.isVoiceActive) {
      _stopTicker();
      _bands = List<double>.filled(bandCount, 0);
      _level = 0;
      _spectrumLive = false;
      _emit(
        _state.copyWith(
          status: PreviewAudioStatus.completed,
          position: Duration.zero,
          bands: List.unmodifiable(_bands),
          level: 0,
          spectrumLive: false,
          clearMessage: true,
        ),
      );
      return;
    }
    final now = DateTime.now();
    final lastFrame = _lastFrameAt;
    final stale =
        lastFrame == null || now.difference(lastFrame).inMilliseconds > 110;
    if (stale) {
      _bands = [for (final band in _bands) math.max(0.0, band * 0.82)];
      _level = _level * 0.82;
      if (_level < 0.004) _level = 0;
    }
    final position = _engine.position;
    _emit(
      _state.copyWith(
        position: position,
        bands: List.unmodifiable(_bands),
        level: _level,
        spectrumLive: _spectrumLive,
      ),
    );
  }

  void _pause() {
    try {
      _engine.pause();
    } catch (_) {}
    _stopTicker();
    final position = _engine.position;
    _bands = List<double>.filled(bandCount, 0);
    _level = 0;
    _spectrumLive = false;
    _lastFrameAt = null;
    _emit(
      _state.copyWith(
        status: PreviewAudioStatus.paused,
        position: position,
        bands: List.unmodifiable(_bands),
        level: 0,
        spectrumLive: false,
      ),
    );
  }

  void _resume() {
    if (!_engine.isVoiceActive) {
      unawaited(start());
      return;
    }
    try {
      _engine.resume();
    } catch (_) {
      unawaited(start());
      return;
    }
    _lastFrameAt = null;
    _spectrumLive = false;
    _emit(_state.copyWith(status: PreviewAudioStatus.playing));
    _startTicker();
  }

  Future<void> seek(Duration target) async {
    if (!_state.canSeek) return;
    var clamped = target;
    if (clamped < Duration.zero) clamped = Duration.zero;
    if (clamped > _state.duration) clamped = _state.duration;
    try {
      await _engine.seek(clamped);
    } catch (_) {
      return;
    }
    if (_disposed) return;
    _emit(_state.copyWith(position: clamped));
  }

  Future<void> stop() async {
    _stopTicker();
    _bands = List<double>.filled(bandCount, 0);
    _level = 0;
    _spectrumLive = false;
    try {
      await _engine.stop();
    } catch (_) {}
    if (_disposed) return;
    _emit(const PreviewAudioState());
  }

  void resetSource() {
    _resolvedUrl = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicker();
    unawaited(_frameSub?.cancel());
    _frameSub = null;
    unawaited(_engine.dispose());
    super.dispose();
  }
}
