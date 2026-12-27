import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';

class IgdbClient {
  IgdbClient(this._dio, {String? clientId, String? clientSecret})
    : _clientId = clientId ?? AppConfig.igdbClientId,
      _clientSecret = clientSecret ?? AppConfig.igdbClientSecret;

  final Dio _dio;
  final String _clientId;
  final String _clientSecret;

  String? _token;

  bool get isConfigured => _clientId.isNotEmpty && _clientSecret.isNotEmpty;

  Future<String> token({bool forceRefresh = false}) async {
    if (!isConfigured) {
      throw StateError('IGDB credentials are not configured.');
    }
    if (!forceRefresh && _token != null) return _token!;
    final response = await _dio.post<Map<String, dynamic>>(
      'https://id.twitch.tv/oauth2/token',
      queryParameters: {
        'client_id': _clientId,
        'client_secret': _clientSecret,
        'grant_type': 'client_credentials',
      },
    );
    final token = response.data?['access_token'] as String?;
    if (token == null) {
      throw StateError('Twitch did not return an access token.');
    }
    _token = token;
    return token;
  }

  void invalidate() => _token = null;

  Future<List<Map<String, dynamic>>> queryGames(String apicalypse) async {
    var accessToken = await token();
    Future<List<Map<String, dynamic>>> run() async {
      final response = await _dio.post<List<dynamic>>(
        'https://api.igdb.com/v4/games',
        data: apicalypse,
        options: Options(
          headers: {
            'Client-ID': _clientId,
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'text/plain',
          },
        ),
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    try {
      return await run();
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        invalidate();
        accessToken = await token(forceRefresh: true);
        return run();
      }
      rethrow;
    }
  }
}
