import 'package:flutter_test/flutter_test.dart';
import 'package:showcard/core/config/app_config.dart';

void main() {
  group('AppConfig.parseDotEnv', () {
    test('parses plain keys and ignores comments and blank lines', () {
      final values = AppConfig.parseDotEnv('''
TMDB_API_KEY=abc123

IGDB_CLIENT_ID = client-id
''');
      expect(values, {'TMDB_API_KEY': 'abc123', 'IGDB_CLIENT_ID': 'client-id'});
    });

    test('handles BOM, export prefix, quotes and inline comments', () {
      final values = AppConfig.parseDotEnv(
        '\uFEFFexport SPOTIFY_CLIENT_ID="my id"\n'
        "SPOTIFY_CLIENT_SECRET = 'my secret'\n"
        'EMPTY_KEY=\n',
      );
      expect(values['SPOTIFY_CLIENT_ID'], 'my id');
      expect(values['SPOTIFY_CLIENT_SECRET'], 'my secret');
      expect(values['EMPTY_KEY'], '');
    });

    test('ignores malformed lines', () {
      expect(AppConfig.parseDotEnv('JUST_A_LINE\n=value\nA=b=c'), {'A': 'b=c'});
    });
  });
}
