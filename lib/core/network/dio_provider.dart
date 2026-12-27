import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../logging/app_logger.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 18),
      sendTimeout: const Duration(seconds: 12),
      headers: kIsWeb ? null : const {'User-Agent': 'Showcard/2.0'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (error, handler) {
        AppLogger.warn(
          'HTTP ${error.response?.statusCode ?? '-'} ${error.requestOptions.uri.host}${error.requestOptions.uri.path}',
          error: error.message,
          name: 'network',
        );
        handler.next(error);
      },
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});
