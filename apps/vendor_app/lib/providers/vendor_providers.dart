import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config.dart';
import '../core/network.dart';

final vendorStorageProvider = Provider((ref) => VendorTokenStorage());
final vendorBaseUrlProvider = StateProvider<String>((ref) => VendorAppConfig.defaultBaseUrl);
final vendorApiProvider = Provider<VendorApiClient>((ref) {
  return VendorApiClient(
    storage: ref.read(vendorStorageProvider),
    baseUrl: ref.watch(vendorBaseUrlProvider),
  );
});
final vendorRealtimeProvider = Provider((ref) => VendorRealtimeService());

class VendorAuthState {
  final bool loading;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? vendor;
  final String? token;
  final String? error;

  const VendorAuthState({this.loading = false, this.user, this.vendor, this.token, this.error});

  bool get isAuthenticated => token != null && user != null;
}

class VendorAuthNotifier extends StateNotifier<VendorAuthState> {
  final Ref ref;
  VendorAuthNotifier(this.ref) : super(const VendorAuthState());

  Future<bool> login(String identifier, String password) async {
    state = const VendorAuthState(loading: true);
    try {
      final api = ref.read(vendorApiProvider);
      final res = await api.dio.post('/auth/login', data: {
        'identifier': identifier,
        'password': password,
        'portal': 'VENDOR',
      });
      final data = Map<String, dynamic>.from(res.data['data']);
      final token = data['token'] as String;
      await ref.read(vendorStorageProvider).save(token);

      state = VendorAuthState(
        loading: false,
        user: Map<String, dynamic>.from(data['user']),
        vendor: data['vendor'] != null ? Map<String, dynamic>.from(data['vendor']) : null,
        token: token,
      );

      ref.read(vendorRealtimeProvider).connect(
            baseUrl: ref.read(vendorBaseUrlProvider),
            token: token,
            onOrderEvent: (evt) {
              final id = evt['orderId']?.toString() ?? '';
              final st = evt['status']?.toString() ?? 'NEW';
              ref.read(vendorOpsProvider.notifier).setLiveBanner('Order $id • $st');
              ref.read(vendorOpsProvider.notifier).refreshAll();
            },
          );

      // Register FCM in background without blocking login
      VendorRealtimeService.initFcmSafely().then((fcm) {
        if (fcm != null) {
          api.dio.post('/auth/fcm-token', data: {'token': fcm}).catchError(
            (_) => Response(requestOptions: RequestOptions()),
          );
        }
      });

      await ref.read(vendorOpsProvider.notifier).refreshAll();
      return true;
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? (e.response?.data['message'] ?? 'Login failed') : 'Connection failed';
      state = VendorAuthState(loading: false, error: msg.toString());
      return false;
    }
  }

  Future<String> forgotPassword(String identifier) async {
    try {
      final res = await ref.read(vendorApiProvider).dio.post('/auth/forgot-password', data: {'identifier': identifier});
      return res.data['data']['message'] ?? 'Password reset requested';
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Failed to request reset';
    }
  }

  Future<void> logout() async {
    ref.read(vendorRealtimeProvider).disconnect();
    await ref.read(vendorStorageProvider).clear();
    state = const VendorAuthState();
  }
}

final vendorAuthProvider = StateNotifierProvider<VendorAuthNotifier, VendorAuthState>((ref) => VendorAuthNotifier(ref));

class VendorOpsState {
  final bool loading;
  final List<Map<String, dynamic>> orders;
  final List<Map<String, dynamic>> foodItems;
  final List<Map<String, dynamic>> inventory;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> notifications;
  final Map<String, dynamic>? report;
  final String? liveBanner;
  final String? error;

  const VendorOpsState({
    this.loading = false,
    this.orders = const [],
    this.foodItems = const [],
    this.inventory = const [],
    this.categories = const [],
    this.notifications = const [],
    this.report,
    this.liveBanner,
    this.error,
  });

  int get unreadNotificationCount => notifications.where((n) => n['isRead'] != true).length;

  VendorOpsState copyWith({
    bool? loading,
    List<Map<String, dynamic>>? orders,
    List<Map<String, dynamic>>? foodItems,
    List<Map<String, dynamic>>? inventory,
    List<Map<String, dynamic>>? categories,
    List<Map<String, dynamic>>? notifications,
    Map<String, dynamic>? report,
    String? liveBanner,
    String? error,
  }) {
    return VendorOpsState(
      loading: loading ?? this.loading,
      orders: orders ?? this.orders,
      foodItems: foodItems ?? this.foodItems,
      inventory: inventory ?? this.inventory,
      categories: categories ?? this.categories,
      notifications: notifications ?? this.notifications,
      report: report ?? this.report,
      liveBanner: liveBanner ?? this.liveBanner,
      error: error,
    );
  }
}

class VendorOpsNotifier extends StateNotifier<VendorOpsState> {
  final Ref ref;
  VendorOpsNotifier(this.ref) : super(const VendorOpsState());

  void setLiveBanner(String msg) {
    state = state.copyWith(liveBanner: msg);
  }

  void clearLiveBanner() {
    state = VendorOpsState(
      loading: state.loading,
      orders: state.orders,
      foodItems: state.foodItems,
      inventory: state.inventory,
      categories: state.categories,
      notifications: state.notifications,
      report: state.report,
      liveBanner: null,
      error: state.error,
    );
  }

  Future<void> markNotificationRead(String id) async {
    try {
      await ref.read(vendorApiProvider).dio.patch('/notifications/$id/read');
      await refreshAll();
    } catch (_) {}
  }

  Future<void> refreshAll() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final api = ref.read(vendorApiProvider);
      final responses = await Future.wait([
        api.dio.get('/vendors/orders'),
        api.dio.get('/food-items'),
        api.dio.get('/inventory'),
        api.dio.get('/categories'),
        api.dio.get('/reports/overview'),
        api.dio.get('/notifications'),
      ]);
      state = VendorOpsState(
        loading: false,
        orders: List<Map<String, dynamic>>.from(responses[0].data['data']),
        foodItems: List<Map<String, dynamic>>.from(responses[1].data['data']),
        inventory: List<Map<String, dynamic>>.from(responses[2].data['data']),
        categories: List<Map<String, dynamic>>.from(responses[3].data['data']),
        report: Map<String, dynamic>.from(responses[4].data['data']),
        notifications: List<Map<String, dynamic>>.from(responses[5].data['data'] ?? []),
        liveBanner: state.liveBanner,
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<String?> acceptOrder(String orderId) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.post('/vendors/orders/$orderId/accept');
      await refreshAll();
    });
  }

  Future<String?> rejectOrder(String orderId, String reason) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.post('/vendors/orders/$orderId/reject', data: {'reason': reason});
      await refreshAll();
    });
  }

  Future<String?> updateOrderStatus(String orderId, String status, {String? pickupOtp}) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.patch('/vendors/orders/$orderId/status', data: {
        'status': status,
        if (pickupOtp != null && pickupOtp.isNotEmpty) 'pickupOtp': pickupOtp,
      });
      await refreshAll();
    });
  }

  Future<String?> toggleAvailability(String foodItemId, bool isAvailable) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.patch('/food-items/$foodItemId/availability', data: {'isAvailable': isAvailable});
      await refreshAll();
    });
  }

  Future<String?> createFoodItem(Map<String, dynamic> payload) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.post('/food-items', data: payload);
      await refreshAll();
    });
  }

  Future<String?> updateFoodItem(String id, Map<String, dynamic> payload) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.patch('/food-items/$id', data: payload);
      await refreshAll();
    });
  }

  Future<String?> removeFoodItem(String id) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.delete('/food-items/$id');
      await refreshAll();
    });
  }

  Future<String?> adjustInventory(String foodItemId, int delta, String reason) async {
    return _guardAction(() async {
      await ref.read(vendorApiProvider).dio.post('/inventory/$foodItemId/adjust', data: {
        'delta': delta,
        'reason': reason,
      });
      await refreshAll();
    });
  }

  Future<String?> _guardAction(Future<void> Function() fn) async {
    try {
      await fn();
      return null;
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Operation failed';
    }
  }
}

final vendorOpsProvider = StateNotifierProvider<VendorOpsNotifier, VendorOpsState>((ref) => VendorOpsNotifier(ref));

final vendorOrderFilterProvider = StateProvider<String>((ref) => 'ACTIVE');
