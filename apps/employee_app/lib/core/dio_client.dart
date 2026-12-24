import 'package:dio/dio.dart';
import 'config.dart';
import 'storage.dart';

class ApiClient {
  late final Dio dio;
  final TokenStorage storage;

  ApiClient({required this.storage, String? baseUrl}) {
    dio = Dio(
      BaseOptions(
        baseUrl: '${baseUrl ?? AppConfig.defaultBaseUrl}/api',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  void setBaseUrl(String baseUrl) {
    dio.options.baseUrl = '$baseUrl/api';
  }
}
