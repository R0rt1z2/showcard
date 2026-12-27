class TimedLyricLine {
  const TimedLyricLine({required this.time, required this.text});

  final Duration time;
  final String text;

  TimedLyricLine copyWith({Duration? time, String? text}) =>
      TimedLyricLine(time: time ?? this.time, text: text ?? this.text);

  Map<String, dynamic> toJson() => {'ms': time.inMilliseconds, 'text': text};

  factory TimedLyricLine.fromJson(Map<String, dynamic> json) => TimedLyricLine(
    time: Duration(milliseconds: (json['ms'] as num?)?.round() ?? 0),
    text: json['text'] as String? ?? '',
  );
}

int timedLyricIndexAt(List<TimedLyricLine> lines, Duration position) {
  var active = -1;
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].time > position) break;
    active = i;
  }
  return active;
}
