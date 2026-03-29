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
          );
}
