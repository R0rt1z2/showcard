import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/timed_lyric.dart';
import '../../../core/network/dio_provider.dart';

export '../../../core/models/timed_lyric.dart';

final lyricsServiceProvider = Provider<LyricsService>(
  (ref) => LyricsService(ref.watch(dioProvider)),
);

class LyricsException implements Exception {
  const LyricsException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LyricsSection {
  const LyricsSection({
    required this.label,
    required this.lines,
    this.timedLines = const [],
  });

  final String label;
  final List<String> lines;

  final List<TimedLyricLine> timedLines;

  bool get hasTiming => timedLines.isNotEmpty;

  String get text => lines.join('\n');
  String get preview => lines.join(' · ');
}

class LyricsResult {
  const LyricsResult({
    required this.trackName,
    required this.artistName,
    required this.albumName,
    required this.lyrics,
    this.syncedLyrics = '',
  });

  final String trackName;
  final String artistName;
  final String albumName;
  final String lyrics;

  final String syncedLyrics;

  bool get hasTiming => timedLines.isNotEmpty;

  List<TimedLyricLine> get timedLines =>
      LyricsService.parseTimedLines(syncedLyrics);

  List<LyricsSection> get sections =>
      LyricsService.sectionsFrom(lyrics, timedLines: timedLines);
}

class LyricsService {
  LyricsService(this._dio);
  final Dio _dio;

  static const _baseUrl = 'https://lrclib.net/api/search';

  static final _timestamp = RegExp(r'\[\d{1,3}:\d{2}(?:[.:]\d{1,3})?\]');
  static final _lrcTimestamp = RegExp(
    r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]',
  );
  static final _sectionTag = RegExp(r'^\s*\[([^\]]+)\]\s*$');

  Future<List<LyricsResult>> search({
    required String trackName,
    String artistName = '',
  }) async {
    final track = trackName.trim();
    final artist = artistName.trim();
    if (track.isEmpty) {
      throw const LyricsException('Add a song title first.');
    }

    Response<dynamic> response;
    try {
      response = await _dio.get<dynamic>(
        _baseUrl,
        queryParameters: {
          'track_name': track,
          if (artist.isNotEmpty) 'artist_name': artist,
        },
        options: Options(
          responseType: ResponseType.json,
          headers: const {'Accept': 'application/json'},
        ),
      );
    } on DioException {
      throw const LyricsException(
        'Lyrics could not be reached. Check your connection and try again.',
      );
    }

    final data = response.data;
    final rawList = switch (data) {
      List() => data,
      Map() when data['data'] is List => data['data'] as List,
      _ => const <dynamic>[],
    };

    final results = <LyricsResult>[];
    final seen = <String>{};
    for (final entry in rawList) {
      if (entry is! Map) continue;
      final name = (entry['trackName'] ?? entry['name'] ?? '')
          .toString()
          .trim();
      final artistName = (entry['artistName'] ?? '').toString().trim();
      final album = (entry['albumName'] ?? '').toString().trim();
      if (entry['instrumental'] == true) continue;
      final plain = (entry['plainLyrics'] ?? '').toString().trim();
      final synced = (entry['syncedLyrics'] ?? '').toString().trim();
      final lyrics = plain.isNotEmpty
          ? plain
          : timedLinesToPlain(parseTimedLines(synced)).trim();
      if (name.isEmpty || lyrics.isEmpty) continue;
      final key =
          '${name.toLowerCase()}|${artistName.toLowerCase()}|${album.toLowerCase()}';
      if (!seen.add(key)) continue;
      results.add(
        LyricsResult(
          trackName: name,
          artistName: artistName,
          albumName: album,
          lyrics: lyrics,
          syncedLyrics: parseTimedLines(synced).isEmpty ? '' : synced,
        ),
      );
      if (results.length >= 8) break;
    }
    return results;
  }

  static String stripTimestamps(String synced) {
    if (synced.trim().isEmpty) return '';
    return synced
        .split(RegExp(r'\r?\n'))
        .map((line) => line.replaceAll(_timestamp, '').trim())
        .where((line) => line.trim().isNotEmpty)
        .join('\n');
  }

  static List<TimedLyricLine> parseTimedLines(String synced) {
    if (synced.trim().isEmpty) return const [];
    final parsed = <({int order, TimedLyricLine line})>[];
    var order = 0;
    for (final raw in synced.replaceAll('\r\n', '\n').split('\n')) {
      final matches = _lrcTimestamp.allMatches(raw).toList();
      if (matches.isEmpty) continue;
      final text = raw.replaceAll(_lrcTimestamp, '').trim();
      if (text.isEmpty) continue;
      for (final match in matches) {
        final minutes = int.tryParse(match.group(1) ?? '') ?? 0;
        final seconds = int.tryParse(match.group(2) ?? '') ?? 0;
        final fractionRaw = match.group(3) ?? '';
        var millis = 0;
        if (fractionRaw.isNotEmpty) {
          final digits = fractionRaw.length >= 3
              ? fractionRaw.substring(0, 3)
              : fractionRaw.padRight(3, '0');
          millis = int.tryParse(digits) ?? 0;
        }
        parsed.add((
          order: order++,
          line: TimedLyricLine(
            time: Duration(
              minutes: minutes,
              seconds: seconds,
              milliseconds: millis,
            ),
            text: text,
          ),
        ));
      }
    }
    parsed.sort((a, b) {
      final byTime = a.line.time.compareTo(b.line.time);
      return byTime != 0 ? byTime : a.order.compareTo(b.order);
    });
    return [for (final entry in parsed) entry.line];
  }

  static String timedLinesToPlain(List<TimedLyricLine> lines) =>
      lines.map((line) => line.text).join('\n');

  static String encodeTimedLines(List<TimedLyricLine> lines) {
    if (lines.isEmpty) return '';
    String two(int value) => value.toString().padLeft(2, '0');
    return lines
        .map((line) {
          final totalMs = line.time.inMilliseconds;
          final minutes = totalMs ~/ 60000;
          final seconds = (totalMs % 60000) ~/ 1000;
          final centis = ((totalMs % 1000) ~/ 10).clamp(0, 99);
          return '[${two(minutes)}:${two(seconds)}.${two(centis)}] ${line.text}';
        })
        .join('\n');
  }

  static List<TimedLyricLine> decodeTimedLines(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.startsWith('[')) return parseTimedLines(trimmed);
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        return [
          for (final entry in decoded)
            if (entry is Map)
              TimedLyricLine.fromJson(Map<String, dynamic>.from(entry)),
        ]..sort((a, b) => a.time.compareTo(b.time));
      }
    } catch (_) {}
    return const [];
  }

  static List<TimedLyricLine> alignToPreviewStart(List<TimedLyricLine> lines) {
    if (lines.isEmpty) return const [];
    final origin = lines.first.time;
    return [
      for (final line in lines)
        line.copyWith(
          time: line.time - origin < Duration.zero
              ? Duration.zero
              : line.time - origin,
        ),
    ];
  }

  static int timedLineIndexAt(List<TimedLyricLine> lines, Duration position) =>
      timedLyricIndexAt(lines, position);

  static List<LyricsSection> sectionsFrom(
    String lyrics, {
    List<TimedLyricLine> timedLines = const [],
  }) {
    final clean = stripTimestamps(lyrics.replaceAll('\r\n', '\n'));
    final plain = <({String label, List<String> lines})>[];
    var pendingLabel = '';
    var current = <String>[];

    void flush() {
      if (current.isEmpty) {
        pendingLabel = '';
        return;
      }
      final label = pendingLabel.isNotEmpty
          ? pendingLabel
          : 'Section ${plain.length + 1}';
      plain.add((label: label, lines: List.of(current)));
      current = [];
      pendingLabel = '';
    }

    for (final rawLine in clean.split('\n')) {
      final line = rawLine.trim();
      final tag = _sectionTag.firstMatch(line);
      if (tag != null) {
        flush();
        pendingLabel = tag.group(1)!.trim();
        continue;
      }
      if (line.isEmpty) {
        flush();
        continue;
      }
      current.add(line);
    }
    flush();

    var parts = plain;
    if (parts.length == 1 && parts.first.lines.length > 6) {
      final lines = parts.first.lines;
      parts = [
        for (var i = 0; i < lines.length; i += 4)
          (
            label: 'Part ${(i ~/ 4) + 1}',
            lines: lines.sublist(
              i,
              i + 4 > lines.length ? lines.length : i + 4,
            ),
          ),
      ];
    }

    var cursor = 0;
    final result = <LyricsSection>[];
    for (final part in parts) {
      final matched = <TimedLyricLine>[];
      if (timedLines.isNotEmpty) {
        for (final line in part.lines) {
          final wanted = line.trim().toLowerCase();
          var found = -1;
          final limit = (cursor + 16).clamp(0, timedLines.length);
          for (var j = cursor; j < limit; j++) {
            if (timedLines[j].text.trim().toLowerCase() == wanted) {
              found = j;
              break;
            }
          }
          if (found >= 0) {
            matched.add(timedLines[found]);
            cursor = found + 1;
          } else if (cursor < timedLines.length) {
            matched.add(timedLines[cursor]);
            cursor++;
          }
        }
      }
      result.add(
        LyricsSection(
          label: part.label,
          lines: part.lines,
          timedLines: matched,
        ),
      );
    }
    return result;
  }
}
