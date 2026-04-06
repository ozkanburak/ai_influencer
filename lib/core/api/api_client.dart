import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

class ApiClient {
  static const String replicateToken =
      'r8_OsYZ9SSVpsOxdLp2vHaXrtRwB8EtMik04poV3';

  final Dio dio;

  ApiClient({Dio? overrideDio})
    : dio =
          overrideDio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.replicate.com/v1/',
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 120),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Token $replicateToken',
              },
            ),
          ) {
    dio.interceptors.add(_RateLimitRetryInterceptor(dio));
  }
}

/// Retries requests that fail with HTTP 429 (Too Many Requests) using an
/// exponential backoff strategy, honoring the `Retry-After` header when
/// present. Up to [maxRetries] attempts are made before the original error
/// is surfaced to the caller.
class _RateLimitRetryInterceptor extends Interceptor {
  _RateLimitRetryInterceptor(this._dio);

  final Dio _dio;
  static const int maxRetries = 3;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    if (response?.statusCode != 429) {
      return handler.next(err);
    }

    final requestOptions = err.requestOptions;
    final attempt = (requestOptions.extra['retry_attempt'] as int?) ?? 0;
    if (attempt >= maxRetries) {
      return handler.next(err);
    }

    final delay = _computeBackoff(attempt, response?.headers);
    await Future.delayed(delay);

    requestOptions.extra['retry_attempt'] = attempt + 1;

    try {
      final retryResponse = await _dio.fetch<dynamic>(requestOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    }
  }

  Duration _computeBackoff(int attempt, Headers? headers) {
    // Honor Retry-After (seconds) when the server provides it.
    final retryAfterHeader = headers?.value('retry-after');
    if (retryAfterHeader != null) {
      final seconds = int.tryParse(retryAfterHeader.trim());
      if (seconds != null && seconds > 0) {
        return Duration(seconds: min(seconds, 30));
      }
    }
    // Exponential backoff: 2s, 4s, 8s (+ small jitter).
    final baseSeconds = pow(2, attempt + 1).toInt();
    final jitterMs = Random().nextInt(400);
    return Duration(seconds: baseSeconds, milliseconds: jitterMs);
  }
}
