class VendorAppConfig {
  static const String _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

  static String get defaultBaseUrl {
    if (_envApiUrl.isNotEmpty) return _envApiUrl;
    return 'https://elior-platos.onrender.com';
  }
}
