import 'package:flutter/foundation.dart';

class VendorAppConfig {
  static const String _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

  static String get defaultBaseUrl {
    if (_envApiUrl.isNotEmpty) return _envApiUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:4000';
    }
    return 'http://localhost:4000';
  }
}
