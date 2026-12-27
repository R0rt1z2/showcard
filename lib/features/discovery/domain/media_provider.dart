import '../../../core/models/media_item.dart';

class MediaProviderException implements Exception {
  const MediaProviderException(this.message, {this.provider = ''});
  final String message;
  final String provider;

  @override
  String toString() => 'MediaProviderException($provider): $message';
}

class ProviderNotConfiguredException extends MediaProviderException {
  const ProviderNotConfiguredException({
    required super.provider,
    required this.requiredKeys,
  }) : super('$provider is not configured. Add $requiredKeys to run it.');

  final String requiredKeys;
}

abstract interface class MediaProvider {
  String get id;

  String get label;

  bool get isConfigured;

  String get configurationHint;

  Set<MediaCategory> get searchCategories;

  Future<List<MediaItem>> search(String query, {MediaKind? kind});
}

class SearchOutcome {
  const SearchOutcome({
    required this.items,
    this.warnings = const [],
    this.notConfigured = const [],
  });
  final List<MediaItem> items;
  final List<String> warnings;
  final List<String> notConfigured;

  bool get isEmpty => items.isEmpty;
}
