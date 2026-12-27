import '../../../core/models/media_item.dart';

enum LinkProvider {
  spotify,
  appleMusic,
  deezer,
  youtube,
  youtubeMusic,
  soundcloud,
  tmdb,
  igdb,
  unknown;

  String get label => switch (this) {
    LinkProvider.spotify => 'Spotify',
    LinkProvider.appleMusic => 'Apple Music',
    LinkProvider.deezer => 'Deezer',
    LinkProvider.youtube => 'YouTube',
    LinkProvider.youtubeMusic => 'YouTube Music',
    LinkProvider.soundcloud => 'SoundCloud',
    LinkProvider.tmdb => 'TMDB',
    LinkProvider.igdb => 'IGDB',
    LinkProvider.unknown => 'Web link',
  };
}

class DetectedLink {
  const DetectedLink({
    required this.provider,
    required this.kind,
    required this.url,
    this.resourceType = '',
    this.resourceId = '',
  });

  final LinkProvider provider;
  final MediaKind kind;

  final String url;

  final String resourceType;
  final String resourceId;

  String get providerLabel => provider.label;

  String get description =>
      resourceType.isEmpty ? providerLabel : '$providerLabel · $resourceType';

  @override
  bool operator ==(Object other) =>
      other is DetectedLink &&
      other.provider == provider &&
      other.kind == kind &&
      other.url == url &&
      other.resourceType == resourceType &&
      other.resourceId == resourceId;

  @override
  int get hashCode =>
      Object.hash(provider, kind, url, resourceType, resourceId);

  @override
  String toString() =>
      'DetectedLink($provider, $resourceType, $resourceId, $url)';
}
