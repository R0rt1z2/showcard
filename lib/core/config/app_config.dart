import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class AppConfig {
  static final Map<String, String> _dotEnv = {};
  static bool _loaded = false;
  static String? _loadError;

  static const providerKeyNames = <String>[
    'TMDB_API_KEY',
    'IGDB_CLIENT_ID',
    'IGDB_CLIENT_SECRET',
    'SPOTIFY_CLIENT_ID',
    'SPOTIFY_CLIENT_SECRET',
  ];

  static Future<void> load() async {
    _dotEnv.clear();
    _loadError = null;
    try {
      final raw = await rootBundle.loadString('.env.example', cache: false);
      _dotEnv.addAll(parseDotEnv(raw));
      _loaded = true;
      final empty = providerKeyNames
          .where((key) => (_dotEnv[key] ?? '').isEmpty)
          .toList();
      if (empty.isNotEmpty) {
        debugPrint(
          'Showcard config: bundled config has empty values for ${empty.join(', ')}',
        );
      }
    } catch (error) {
      _loaded = true;
      _loadError = error.toString();
      debugPrint(
        'Showcard config: could not read the bundled config ($error). Falling back to --dart-define values.',
      );
    }
  }

  static Map<String, String> parseDotEnv(String raw) {
    final result = <String, String>{};
    final text = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
    for (final line in text.split(RegExp(r'\r?\n'))) {
      var trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      if (trimmed.startsWith('export ')) trimmed = trimmed.substring(7).trim();
      final index = trimmed.indexOf('=');
      if (index <= 0) continue;
      final key = trimmed.substring(0, index).trim();
      if (key.isEmpty) continue;
      var value = trimmed.substring(index + 1).trim();
      final quote = value.isNotEmpty ? value[0] : '';
      if (value.length >= 2 &&
          (quote == '"' || quote == "'") &&
          value.endsWith(quote)) {
        value = value.substring(1, value.length - 1);
        if (quote == '"') {
          value = value.replaceAll(r'\n', '\n').replaceAll(r'\"', '"');
        }
      } else {
        final comment = value.indexOf(' #');
        if (comment >= 0) value = value.substring(0, comment).trim();
      }
      result[key] = value;
    }
    return result;
  }

  static String _read(String key, String compileTime) {
    final runtime = _dotEnv[key];
    if (runtime != null && runtime.isNotEmpty) return runtime;
    return compileTime;
  }

  static String get tmdbApiKey =>
      _read('TMDB_API_KEY', const String.fromEnvironment('TMDB_API_KEY'));
  static String get igdbClientId =>
      _read('IGDB_CLIENT_ID', const String.fromEnvironment('IGDB_CLIENT_ID'));
  static String get igdbClientSecret => _read(
    'IGDB_CLIENT_SECRET',
    const String.fromEnvironment('IGDB_CLIENT_SECRET'),
  );
  static String get spotifyClientId => _read(
    'SPOTIFY_CLIENT_ID',
    const String.fromEnvironment('SPOTIFY_CLIENT_ID'),
  );
  static String get spotifyClientSecret => _read(
    'SPOTIFY_CLIENT_SECRET',
    const String.fromEnvironment('SPOTIFY_CLIENT_SECRET'),
  );

  static bool get hasTmdb => tmdbApiKey.isNotEmpty;
  static bool get hasIgdb =>
      igdbClientId.isNotEmpty && igdbClientSecret.isNotEmpty;
  static bool get hasSpotify =>
      spotifyClientId.isNotEmpty && spotifyClientSecret.isNotEmpty;

  static bool get isLoaded => _loaded;

  static String? get loadError => _loadError;

  static List<String> get presentKeys {
    final keys = providerKeyNames.where(_dotEnv.containsKey).toList();
    return [
      ...keys,
      ..._dotEnv.keys.where((key) => !providerKeyNames.contains(key)),
    ];
  }

  static List<String> get emptyDotEnvKeys => providerKeyNames
      .where((key) => _dotEnv.containsKey(key) && _dotEnv[key]!.isEmpty)
      .toList();

  static List<String> get absentDotEnvKeys =>
      providerKeyNames.where((key) => !_dotEnv.containsKey(key)).toList();
}
