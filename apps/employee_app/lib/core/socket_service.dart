import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

typedef OrderEventCallback = void Function(Map<String, dynamic> payload);

class RealtimeService {
  io.Socket? _socket;

  void connect({
    required String baseUrl,
    required String token,
    required OrderEventCallback onOrderUpdate,
    OrderEventCallback? onFoodUpdate,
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

    const orderEvents = [
      'order.created',
      'order.accepted',
      'order.rejected',
      'order.preparing',
      'order.ready',
      'order.completed',
      'order.cancelled',
    ];

    for (final evt in orderEvents) {
      _socket?.on(evt, (data) {
        if (data is Map) {
          onOrderUpdate(Map<String, dynamic>.from(data));
        }
      });
    }

    _socket?.on('food.availability_updated', (data) {
      if (data is Map && onFoodUpdate != null) {
        onFoodUpdate(Map<String, dynamic>.from(data));
      }
    });

    _socket?.connect();
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  /// Safely initializes FCM if Firebase config files exist; falls back silently in local demo mode.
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
