import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorage {
  Future<void> saveToken(String token);
  Future<String?> readToken();
  Future<void> clearToken();
}

class SecureTokenStorage implements TokenStorage {
  static const _key = 'elior_employee_jwt';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _memoryFallback;

  @override
  Future<void> saveToken(String token) async {
    _memoryFallback = token;
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _key) ?? _memoryFallback;
    } catch (_) {
      return _memoryFallback;
    }
  }

  @override
  Future<void> clearToken() async {
    _memoryFallback = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}
