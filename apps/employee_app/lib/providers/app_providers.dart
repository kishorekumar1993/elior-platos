import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config.dart';
import '../core/dio_client.dart';
import '../core/socket_service.dart';
import '../core/storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

final baseUrlProvider = StateProvider<String>((ref) => AppConfig.defaultBaseUrl);

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.read(tokenStorageProvider);
  final baseUrl = ref.watch(baseUrlProvider);
  return ApiClient(storage: storage, baseUrl: baseUrl);
});

final realtimeServiceProvider = Provider<RealtimeService>((ref) => RealtimeService());

class AuthState {
  final bool isLoading;
  final Map<String, dynamic>? user;
  final String? token;
  final String? error;

  const AuthState({this.isLoading = false, this.user, this.token, this.error});

  bool get isAuthenticated => token != null && user != null;

  AuthState copyWith({bool? isLoading, Map<String, dynamic>? user, String? token, String? error}) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      token: token ?? this.token,
      error: error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  AuthNotifier(this.ref) : super(const AuthState());

  Future<bool> login(String identifier, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.post('/auth/login', data: {
        'identifier': identifier,
        'password': password,
        'portal': 'EMPLOYEE',
      });
      final data = Map<String, dynamic>.from(res.data['data']);
      final token = data['token'] as String;
      final user = Map<String, dynamic>.from(data['user']);

      await ref.read(tokenStorageProvider).saveToken(token);
      state = AuthState(isLoading: false, user: user, token: token);

      // Connect Socket.IO & safely register FCM token
      ref.read(realtimeServiceProvider).connect(
            baseUrl: ref.read(baseUrlProvider),
            token: token,
            onOrderUpdate: (evt) {
              ref.read(ordersProvider.notifier).fetchOrders();
              ref.read(notificationsProvider.notifier).fetchNotifications();
              final status = evt['status']?.toString() ?? 'updated';
              final orderId = evt['orderId']?.toString() ?? '';
              ref.read(notificationsProvider.notifier).pushBanner('Order $orderId is now $status');
            },
            onFoodUpdate: (_) {
              ref.read(catalogProvider.notifier).refreshFoodItems();
            },
          );

      // Register FCM in background without blocking login
      RealtimeService.initFcmSafely().then((fcmToken) {
        if (fcmToken != null) {
          api.dio.post('/auth/fcm-token', data: {'token': fcmToken}).catchError(
            (_) => Response(requestOptions: RequestOptions()),
          );
        }
      });

      await Future.wait([
        ref.read(catalogProvider.notifier).loadInitial(user['cafeteriaId']),
        ref.read(cartProvider.notifier).fetchCart(),
        ref.read(ordersProvider.notifier).fetchOrders(),
        ref.read(notificationsProvider.notifier).fetchNotifications(),
      ]);
      return true;
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? (e.response?.data['message'] ?? 'Login failed') : 'Connection failed';
      state = state.copyWith(isLoading: false, error: msg.toString());
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<String> forgotPassword(String identifier) async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.post('/auth/forgot-password', data: {'identifier': identifier});
      return res.data['data']['message'] ?? 'Password reset requested.';
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Could not process request';
    }
  }

  Future<void> logout() async {
    ref.read(realtimeServiceProvider).disconnect();
    await ref.read(tokenStorageProvider).clearToken();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) => AuthNotifier(ref));

// Catalog (Cafeterias, Categories, Food Items)
class CatalogState {
  final bool loading;
  final List<Map<String, dynamic>> cafeterias;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> foodItems;
  final String? selectedCafeteriaId;
  final String? selectedCategoryId;
  final String searchQuery;

  const CatalogState({
    this.loading = false,
    this.cafeterias = const [],
    this.categories = const [],
    this.foodItems = const [],
    this.selectedCafeteriaId,
    this.selectedCategoryId,
    this.searchQuery = '',
  });

  CatalogState copyWith({
    bool? loading,
    List<Map<String, dynamic>>? cafeterias,
    List<Map<String, dynamic>>? categories,
    List<Map<String, dynamic>>? foodItems,
    String? selectedCafeteriaId,
    String? selectedCategoryId,
    bool clearCategory = false,
    String? searchQuery,
  }) {
    return CatalogState(
      loading: loading ?? this.loading,
      cafeterias: cafeterias ?? this.cafeterias,
      categories: categories ?? this.categories,
      foodItems: foodItems ?? this.foodItems,
      selectedCafeteriaId: selectedCafeteriaId ?? this.selectedCafeteriaId,
      selectedCategoryId: clearCategory ? null : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class CatalogNotifier extends StateNotifier<CatalogState> {
  final Ref ref;
  CatalogNotifier(this.ref) : super(const CatalogState());

  Future<void> loadInitial(String? defaultCafeteriaId) async {
    state = state.copyWith(loading: true);
    try {
      final api = ref.read(apiClientProvider);
      final responses = await Future.wait([
        api.dio.get('/cafeterias'),
        api.dio.get('/categories'),
        api.dio.get('/food-items', queryParameters: {
          if (defaultCafeteriaId != null) 'cafeteriaId': defaultCafeteriaId,
        }),
      ]);
      final cafs = List<Map<String, dynamic>>.from(responses[0].data['data']);
      final cats = List<Map<String, dynamic>>.from(responses[1].data['data']);
      final items = List<Map<String, dynamic>>.from(responses[2].data['data']);
      final activeCafId = defaultCafeteriaId ?? (cafs.isNotEmpty ? cafs.first['id'] : null);
      state = state.copyWith(
        cafeterias: cafs,
        categories: cats,
        foodItems: items,
        selectedCafeteriaId: activeCafId,
      );
      if (defaultCafeteriaId == null && activeCafId != null) {
        await refreshFoodItems();
      }
    } finally {
      state = state.copyWith(loading: false);
    }
  }

  Future<void> selectCafeteria(String cafeteriaId) async {
    state = state.copyWith(selectedCafeteriaId: cafeteriaId);
    await refreshFoodItems();
  }

  Future<void> selectCategory(String? categoryId) async {
    state = state.copyWith(selectedCategoryId: categoryId, clearCategory: categoryId == null);
    await refreshFoodItems();
  }

  Future<void> setSearch(String query) async {
    state = state.copyWith(searchQuery: query);
    await refreshFoodItems();
  }

  Future<void> refreshFoodItems() async {
    final api = ref.read(apiClientProvider);
    final query = <String, dynamic>{};
    if (state.selectedCafeteriaId != null) query['cafeteriaId'] = state.selectedCafeteriaId;
    if (state.selectedCategoryId != null) query['categoryId'] = state.selectedCategoryId;
    if (state.searchQuery.trim().isNotEmpty) query['search'] = state.searchQuery.trim();

    final res = await api.dio.get('/food-items', queryParameters: query);
    final items = List<Map<String, dynamic>>.from(res.data['data']);
    state = state.copyWith(foodItems: items, loading: false);
  }
}

final catalogProvider = StateNotifierProvider<CatalogNotifier, CatalogState>((ref) => CatalogNotifier(ref));

// Cart
class CartState {
  final bool loading;
  final List<Map<String, dynamic>> items;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final String? cafeteriaId;
  final String? error;

  const CartState({
    this.loading = false,
    this.items = const [],
    this.subtotal = 0,
    this.taxAmount = 0,
    this.totalAmount = 0,
    this.cafeteriaId,
    this.error,
  });

  int get totalCount => items.fold(0, (sum, i) => sum + ((i['quantity'] as num?)?.toInt() ?? 0));

  Map<String, dynamic>? findCartItemByFoodId(String foodItemId) {
    for (final i in items) {
      if (i['foodItemId']?.toString() == foodItemId) return i;
    }
    return null;
  }
}

class CartNotifier extends StateNotifier<CartState> {
  final Ref ref;
  CartNotifier(this.ref) : super(const CartState());

  void _applyCartJson(Map<String, dynamic> data) {
    state = CartState(
      loading: false,
      items: List<Map<String, dynamic>>.from(data['items'] ?? []),
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0,
      taxAmount: (data['taxAmount'] as num?)?.toDouble() ?? 0,
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0,
      cafeteriaId: data['cafeteriaId'] as String?,
    );
  }

  Future<void> fetchCart() async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.get('/cart');
      _applyCartJson(Map<String, dynamic>.from(res.data['data']));
    } catch (_) {}
  }

  Future<String?> addItem({
    required String foodItemId,
    required int quantity,
    List<Map<String, dynamic>> customizations = const [],
    String specialInstructions = '',
  }) async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.post('/cart/items', data: {
        'foodItemId': foodItemId,
        'quantity': quantity,
        'customizations': customizations,
        'specialInstructions': specialInstructions,
      });
      _applyCartJson(Map<String, dynamic>.from(res.data['data']));
      return null;
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Could not add item to cart';
    }
  }

  Future<String?> updateQuantity(String itemId, int quantity) async {
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.patch('/cart/items/$itemId', data: {'quantity': quantity});
      _applyCartJson(Map<String, dynamic>.from(res.data['data']));
      return null;
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Update failed';
    }
  }

  Future<void> clearCart() async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.delete('/cart');
    _applyCartJson(Map<String, dynamic>.from(res.data['data']));
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) => CartNotifier(ref));

// Orders
class OrdersState {
  final bool loading;
  final List<Map<String, dynamic>> orders;
  final String? error;

  const OrdersState({this.loading = false, this.orders = const [], this.error});

  List<Map<String, dynamic>> get activeOrders => orders
      .where((o) => !['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status']))
      .toList();

  List<Map<String, dynamic>> get pastOrders => orders
      .where((o) => ['COMPLETED', 'REJECTED', 'CANCELLED'].contains(o['status']))
      .toList();
}

class OrdersNotifier extends StateNotifier<OrdersState> {
  final Ref ref;
  OrdersNotifier(this.ref) : super(const OrdersState());

  Future<void> fetchOrders() async {
    state = OrdersState(loading: true, orders: state.orders);
    try {
      final api = ref.read(apiClientProvider);
      final res = await api.dio.get('/orders');
      state = OrdersState(
        loading: false,
        orders: List<Map<String, dynamic>>.from(res.data['data']),
      );
    } catch (e) {
      state = OrdersState(loading: false, orders: state.orders, error: e.toString());
    }
  }

  Future<Map<String, dynamic>> checkout({
    required String cafeteriaId,
    required String pickupSlot,
    required String paymentMode,
    required String simulateOutcome,
    String? specialInstructions,
  }) async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.post('/orders', data: {
      'cafeteriaId': cafeteriaId,
      'useCart': true,
      'pickupSlot': pickupSlot,
      'paymentMode': paymentMode,
      'simulateOutcome': simulateOutcome,
      'specialInstructions': specialInstructions ?? '',
      'idempotencyKey': 'EMP-${DateTime.now().millisecondsSinceEpoch}',
    });
    await fetchOrders();
    await ref.read(cartProvider.notifier).fetchCart();
    await ref.read(catalogProvider.notifier).refreshFoodItems();
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> completePendingPayment(String orderId) async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.post('/payments/simulate', data: {
      'orderId': orderId,
      'outcome': 'SUCCESS',
    });
    await fetchOrders();
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<String?> cancelOrder(String orderId) async {
    try {
      final api = ref.read(apiClientProvider);
      await api.dio.post('/orders/$orderId/cancel', data: {'reason': 'Cancelled by employee'});
      await fetchOrders();
      return null;
    } on DioException catch (e) {
      return e.response?.data?['message']?.toString() ?? 'Cancellation failed';
    }
  }
}

final ordersProvider = StateNotifierProvider<OrdersNotifier, OrdersState>((ref) => OrdersNotifier(ref));

class NotificationsState {
  final List<Map<String, dynamic>> items;
  final String? liveBanner;

  const NotificationsState({this.items = const [], this.liveBanner});

  int get unreadCount => items.where((n) => n['isRead'] != true).length;
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final Ref ref;
  NotificationsNotifier(this.ref) : super(const NotificationsState());

  Future<void> fetchNotifications() async {
    try {
      final res = await ref.read(apiClientProvider).dio.get('/notifications');
      state = NotificationsState(
        items: List<Map<String, dynamic>>.from(res.data['data'] ?? []),
        liveBanner: state.liveBanner,
      );
    } catch (_) {}
  }

  Future<void> markRead(String id) async {
    try {
      await ref.read(apiClientProvider).dio.patch('/notifications/$id/read');
      await fetchNotifications();
    } catch (_) {}
  }

  void pushBanner(String message) {
    state = NotificationsState(items: state.items, liveBanner: message);
  }

  void clearBanner() {
    state = NotificationsState(items: state.items, liveBanner: null);
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) => NotificationsNotifier(ref));
