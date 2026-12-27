enum MediaKind {
  movie,
  tvShow,
  music,
  game,
  other;

  static MediaKind fromName(String? value) => MediaKind.values.firstWhere(
    (k) => k.name == value,
    orElse: () => MediaKind.other,
  );
}

enum MediaCategory {
  moviesAndSeries,
  music,
  games,
  blankStudio;

  static MediaCategory fromName(String? value) =>
      MediaCategory.values.firstWhere(
        (c) => c.name == value,
        orElse: () => MediaCategory.blankStudio,
      );

  String get label => switch (this) {
    MediaCategory.moviesAndSeries => 'Movies & Series',
    MediaCategory.music => 'Music',
    MediaCategory.games => 'Games',
    MediaCategory.blankStudio => 'Blank Studio',
  };

  String get slug => switch (this) {
    MediaCategory.moviesAndSeries => 'movies',
    MediaCategory.music => 'music',
    MediaCategory.games => 'games',
    MediaCategory.blankStudio => 'blank',
  };

  static MediaCategory? fromSlug(String slug) => switch (slug) {
    'movies' => MediaCategory.moviesAndSeries,
    'music' => MediaCategory.music,
    'games' => MediaCategory.games,
    _ => null,
  };
}

extension MediaKindCategory on MediaKind {
  MediaCategory get category => switch (this) {
    MediaKind.movie || MediaKind.tvShow => MediaCategory.moviesAndSeries,
    MediaKind.music => MediaCategory.music,
    MediaKind.game => MediaCategory.games,
    MediaKind.other => MediaCategory.blankStudio,
  };

  String get label => switch (this) {
    MediaKind.movie => 'Movie',
    MediaKind.tvShow => 'Series',
    MediaKind.music => 'Music',
    MediaKind.game => 'Game',
    MediaKind.other => 'Media',
  };
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.provider,
    required this.kind,
    required this.title,
    this.subtitle = '',
    this.overview = '',
    this.artworkUrl,
    this.year = '',
    this.genres = '',
    this.sourceUrl,
    this.previewUrl,
    this.typeLabel = '',
  });

  final String id;
  final String provider;
  final MediaKind kind;
  final String title;
  final String subtitle;
  final String overview;
  final String? artworkUrl;
  final String year;
  final String genres;
  final String? sourceUrl;

  final String? previewUrl;
  final String typeLabel;

  MediaCategory get category => kind.category;

  String get displayType => typeLabel.isNotEmpty ? typeLabel : kind.label;

  MediaItem copyWith({
    String? id,
    String? provider,
    MediaKind? kind,
    String? title,
    String? subtitle,
    String? overview,
    String? artworkUrl,
    String? year,
    String? genres,
    String? sourceUrl,
    String? previewUrl,
    String? typeLabel,
  }) => MediaItem(
    id: id ?? this.id,
    provider: provider ?? this.provider,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    overview: overview ?? this.overview,
    artworkUrl: artworkUrl ?? this.artworkUrl,
    year: year ?? this.year,
    genres: genres ?? this.genres,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    previewUrl: previewUrl ?? this.previewUrl,
    typeLabel: typeLabel ?? this.typeLabel,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'provider': provider,
    'kind': kind.name,
    'title': title,
    'subtitle': subtitle,
    'overview': overview,
    'artworkUrl': artworkUrl,
    'year': year,
    'genres': genres,
    'sourceUrl': sourceUrl,
    'previewUrl': previewUrl,
    'typeLabel': typeLabel,
  };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
    id: json['id'] as String? ?? '',
    provider: json['provider'] as String? ?? 'unknown',
    kind: MediaKind.fromName(json['kind'] as String?),
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    overview: json['overview'] as String? ?? '',
    artworkUrl: json['artworkUrl'] as String?,
    year: json['year'] as String? ?? '',
    genres: json['genres'] as String? ?? '',
    sourceUrl: json['sourceUrl'] as String?,
    previewUrl: json['previewUrl'] as String?,
    typeLabel: json['typeLabel'] as String? ?? '',
  );
}
