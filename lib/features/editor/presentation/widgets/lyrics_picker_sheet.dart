import 'package:flutter/material.dart';

import '../../../../shared/theme/showcard_tokens.dart';
import '../../../../shared/widgets/surface_card.dart';
import '../../data/lyrics_service.dart';

class LyricsPickerSheet extends StatefulWidget {
  const LyricsPickerSheet({
    required this.service,
    required this.trackName,
    required this.artistName,
    this.onTimedSelection,
    this.onTimedFullSelection,
    super.key,
  });

  final LyricsService service;
  final String trackName;
  final String artistName;

  final ValueChanged<List<TimedLyricLine>>? onTimedSelection;
  final ValueChanged<List<TimedLyricLine>>? onTimedFullSelection;

  @override
  State<LyricsPickerSheet> createState() => _LyricsPickerSheetState();
}

class _LyricsPickerSheetState extends State<LyricsPickerSheet> {
  bool _loading = true;
  String? _error;
  List<LyricsResult> _results = const [];
  LyricsResult? _selected;

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.service.search(
        trackName: widget.trackName,
        artistName: widget.artistName,
      );
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } on LyricsException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Lyrics could not be loaded. Try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selected != null)
                    IconButton(
                      tooltip: 'Back to results',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => setState(() => _selected = null),
                    ),
                  if (selected != null) const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          selected == null ? 'Find lyrics' : 'Choose a section',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: ShowcardTokens.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selected == null
                              ? [
                                  widget.trackName,
                                  if (widget.artistName.trim().isNotEmpty)
                                    widget.artistName,
                                ].join(' · ')
                              : 'Choose a short card section · full timing stays live in the player',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ShowcardTokens.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(child: _body(selected)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(LyricsResult? selected) {
    if (_loading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ShowcardTokens.muted, height: 1.4),
            ),
            const SizedBox(height: 14),
            FilledButton.tonal(
              onPressed: _search,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (selected != null) {
      final sections = selected.sections;
      if (sections.isEmpty) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Text(
            'This result has no plain lyric lines.',
            style: TextStyle(color: ShowcardTokens.muted),
          ),
        );
      }
      return ListView(
        shrinkWrap: true,
        children: [
          for (final section in sections)
            _SectionTile(
              label: section.label,
              preview: section.preview,
              lineCount: section.lines.length,
              synced: section.hasTiming,
              onTap: () {
                widget.onTimedFullSelection?.call(
                  selected.hasTiming ? selected.timedLines : const [],
                );
                widget.onTimedSelection?.call(section.timedLines);
                Navigator.of(context).pop(section.text);
              },
            ),
        ],
      );
    }
    if (_results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lyrics_outlined,
              size: 34,
              color: ShowcardTokens.faint,
            ),
            const SizedBox(height: 10),
            const Text(
              'No lyrics found.',
              style: TextStyle(
                color: ShowcardTokens.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Check the title and artist, then try again. You can always type or paste lines manually.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ShowcardTokens.muted, height: 1.4),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Type lyrics manually'),
            ),
          ],
        ),
      );
    }
    return ListView(
      shrinkWrap: true,
      children: [
        for (final result in _results)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => setState(() => _selected = result),
              child: Row(
                children: [
                  const Icon(
                    Icons.lyrics_outlined,
                    size: 19,
                    color: ShowcardTokens.textSoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                result.trackName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: ShowcardTokens.text,
                                ),
                              ),
                            ),
                            if (result.hasTiming) ...[
                              const SizedBox(width: 8),
                              const _SyncBadge(),
                            ],
                          ],
                        ),
                        Text(
                          [
                            if (result.artistName.isNotEmpty) result.artistName,
                            if (result.albumName.isNotEmpty) result.albumName,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ShowcardTokens.muted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: ShowcardTokens.faint,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.label,
    required this.preview,
    required this.lineCount,
    required this.onTap,
    this.synced = false,
  });

  final String label;
  final String preview;
  final int lineCount;
  final bool synced;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: ShowcardTokens.text,
                    ),
                  ),
                ),
                if (synced) ...[const _SyncBadge(), const SizedBox(width: 8)],
                Text(
                  '$lineCount lines',
                  style: const TextStyle(
                    color: ShowcardTokens.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (preview.trim().isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                preview,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: ShowcardTokens.muted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  const _SyncBadge();

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.graphic_eq_rounded, size: 11, color: accent),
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
    );
  }
}
