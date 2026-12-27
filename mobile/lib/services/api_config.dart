class ApiConfig {
  /// Configure at build time for Hostinger production or local staging:
  /// flutter build apk --release --dart-define=API_BASE_URL=https://hostelfinder.makdeveloperspk.com/v1
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://hostelfinder.makdeveloperspk.com/v1',
  );
}
