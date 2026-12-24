import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'config.dart';

class VendorTokenStorage {
  static const _key = 'elior_vendor_jwt';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _fallback;

  Future<void> save(String token) async {
    _fallback = token;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  Future<String?> read() async {
    try {
      return await _storage.read(key: _key) ?? _fallback;
    } catch (_) {
      return _fallback;
    }
  }

  Future<void> clear() async {
    _fallback = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

class VendorApiClient {
  late final Dio dio;
  final VendorTokenStorage storage;

  VendorApiClient({required this.storage, String? baseUrl}) {
    dio = Dio(
      BaseOptions(
        baseUrl: '${baseUrl ?? VendorAppConfig.defaultBaseUrl}/api',
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.read();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }
}

class VendorRealtimeService {
  io.Socket? _socket;

  void connect({
    required String baseUrl,
    required String token,
    required void Function(Map<String, dynamic> event) onOrderEvent,
  }) {
    disconnect();
    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .build(),
    );
    const events = [
      'order.created',
      'order.accepted',
      'order.rejected',
      'order.preparing',
      'order.ready',
      'order.completed',
      'order.cancelled',
    ];
    for (final evt in events) {
      _socket?.on(evt, (data) {
        if (data is Map) onOrderEvent(Map<String, dynamic>.from(data));
      });
    }
    _socket?.connect();
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  static Future<String?> initFcmSafely() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      return await messaging.getToken();
    } catch (_) {
      return null;
    }
  }
}
