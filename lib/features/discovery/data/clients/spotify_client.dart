import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';

class SpotifyClient {
  SpotifyClient(this._dio, {String? clientId, String? clientSecret})
    : _clientId = clientId ?? AppConfig.spotifyClientId,
      _clientSecret = clientSecret ?? AppConfig.spotifyClientSecret;

  final Dio _dio;
  final String _clientId;
  final String _clientSecret;

  String? _token;
  DateTime? _expiresAt;

  bool get isConfigured => _clientId.isNotEmpty && _clientSecret.isNotEmpty;

  Future<String> token({bool forceRefresh = false}) async {
    if (!isConfigured) {
      throw StateError('Spotify credentials are not configured.');
    }
    final now = DateTime.now();
    if (!forceRefresh &&
        _token != null &&
        _expiresAt != null &&
        now.isBefore(_expiresAt!)) {
      return _token!;
    }
    final basic = base64Encode(
      Uint8List.fromList(utf8.encode('$_clientId:$_clientSecret')),
    );
    final response = await _dio.post<Map<String, dynamic>>(
      'https://accounts.spotify.com/api/token',
      options: Options(
        headers: {
          'Authorization': 'Basic $basic',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      ),
      data: 'grant_type=client_credentials',
    );
    final data = response.data ?? const {};
    final token = data['access_token'] as String?;
    if (token == null) {
      throw StateError('Spotify did not return an access token.');
    }
    final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
    _token = token;
    _expiresAt = now.add(Duration(seconds: expiresIn - 60));
    return token;
  }

  void invalidate() {
    _token = null;
    _expiresAt = null;
  }

  Future<Response<T>> get<T>(String url, {Map<String, dynamic>? query}) async {
    var accessToken = await token();
    try {
      return await _dio.get<T>(
        url,
        queryParameters: query,
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        invalidate();
        accessToken = await token(forceRefresh: true);
        return _dio.get<T>(
          url,
          queryParameters: query,
          options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
        );
      }
      rethrow;
    }
  }
}
