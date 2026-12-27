import 'package:flutter/material.dart';

import '../../../../shared/theme/showcard_tokens.dart';
import '../../application/preview_audio_controller.dart';

class PreviewAudioBar extends StatelessWidget {
  const PreviewAudioBar({
    required this.state,
    required this.onPlayPause,
    required this.onSeek,
    this.hasTimedLyrics = false,
    super.key,
  });

  final PreviewAudioState state;
  final VoidCallback? onPlayPause;
  final ValueChanged<Duration>? onSeek;
  final bool hasTimedLyrics;

  String get _title => switch (state.status) {
    PreviewAudioStatus.idle => 'Preview audio',
    PreviewAudioStatus.loading => 'Loading preview…',
    PreviewAudioStatus.playing => 'Playing preview',
    PreviewAudioStatus.paused => 'Preview paused',
    PreviewAudioStatus.completed => 'Preview finished · tap to replay',
    PreviewAudioStatus.unavailable =>
      state.message ?? 'No preview audio is available for this track.',
    PreviewAudioStatus.error =>
      state.message ?? 'Preview audio could not play. Try again.',
  };

  String get _buttonTooltip => switch (state.status) {
    PreviewAudioStatus.playing => 'Pause preview',
    PreviewAudioStatus.paused => 'Resume preview',
    PreviewAudioStatus.loading => 'Loading preview',
    PreviewAudioStatus.completed => 'Replay preview',
    PreviewAudioStatus.unavailable ||
    PreviewAudioStatus.error => 'Try preview audio again',
    PreviewAudioStatus.idle => 'Play preview',
  };

  IconData get _buttonIcon => switch (state.status) {
    PreviewAudioStatus.playing => Icons.pause_rounded,
    PreviewAudioStatus.paused => Icons.play_arrow_rounded,
    PreviewAudioStatus.completed => Icons.replay_rounded,
    PreviewAudioStatus.unavailable ||
    PreviewAudioStatus.error => Icons.refresh_rounded,
    PreviewAudioStatus.loading ||
    PreviewAudioStatus.idle => Icons.play_arrow_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isProblem = state.isUnavailable || state.hasError;
    final canPress =
        onPlayPause != null && state.status != PreviewAudioStatus.loading;
    final buttonColor = isProblem
        ? ShowcardTokens.raised
        : accent.withValues(alpha: state.isPlaying ? 1 : 0.92);
    final buttonInk = isProblem
        ? ShowcardTokens.textSoft
        : (accent.computeLuminance() > 0.55
              ? ShowcardTokens.accentInk
              : ShowcardTokens.text);
    return Container(
      decoration: const BoxDecoration(
        color: ShowcardTokens.panel,
        border: Border(top: BorderSide(color: ShowcardTokens.line)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
      child: Row(
        children: [
          Tooltip(
            message: _buttonTooltip,
            child: Semantics(
              button: true,
              label: _buttonTooltip,
              child: InkWell(
                onTap: canPress ? onPlayPause : null,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: buttonColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isProblem
                          ? ShowcardTokens.line
                          : Colors.transparent,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: state.isLoading
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: accent,
                          ),
                        )
                      : Icon(_buttonIcon, size: 21, color: buttonInk),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _title,
                        maxLines: isProblem ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: isProblem ? 12.5 : 13,
                          height: 1.3,
                          fontWeight: isProblem
                              ? FontWeight.w500
                              : FontWeight.w700,
                          color: state.hasError
                              ? ShowcardTokens.danger
                              : isProblem
                              ? ShowcardTokens.textSoft
                              : ShowcardTokens.text,
                        ),
                      ),
                    ),
                    if (hasTimedLyrics && !isProblem) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.graphic_eq_rounded,
                              size: 11,
                              color: accent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Synced',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (state.duration > Duration.zero && !isProblem) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${_format(state.position)} / ${_format(state.duration)}',
                        style: ShowcardType.mono.copyWith(
                          fontSize: 11,
                          color: ShowcardTokens.muted,
                        ),
                      ),
                    ],
                  ],
                ),
                if (!isProblem) ...[
                  const SizedBox(height: 6),
                  _ScrubBar(state: state, accent: accent, onSeek: onSeek),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _format(Duration value) {
    final total = value.inSeconds.clamp(0, 5999);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class _ScrubBar extends StatelessWidget {
  const _ScrubBar({
    required this.state,
    required this.accent,
    required this.onSeek,
  });

  final PreviewAudioState state;
  final Color accent;
  final ValueChanged<Duration>? onSeek;

  @override
  Widget build(BuildContext context) {
    final canSeek = state.canSeek && onSeek != null;
    final progress = state.progress;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void seekTo(double dx) {
          if (!canSeek || width <= 0) return;
          final fraction = (dx / width).clamp(0.0, 1.0);
          onSeek!(
            Duration(
              milliseconds: (state.duration.inMilliseconds * fraction).round(),
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: canSeek
              ? (details) => seekTo(details.localPosition.dx)
              : null,
          onHorizontalDragUpdate: canSeek
              ? (details) => seekTo(details.localPosition.dx)
              : null,
          child: SizedBox(
            height: 16,
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: ShowcardTokens.line,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress <= 0 ? 0 : progress,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: canSeek
                            ? accent
                            : accent.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  if (state.duration > Duration.zero)
                    Align(
                      alignment: Alignment(progress * 2 - 1, 0),
                      child: Container(
                        width: canSeek ? 10 : 7,
                        height: canSeek ? 10 : 7,
                        decoration: BoxDecoration(
                          color: canSeek ? accent : ShowcardTokens.muted,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ShowcardTokens.panel,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
