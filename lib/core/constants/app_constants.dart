class AppConstants {
  const AppConstants._();

  static const String appName = 'RoutePulse';
  static const String appTagline = 'Driver Location & Offline Sync';
  static const String defaultDriverId = 'DRV-4092';
  static const String logoAssetPath = 'assets/images/app_logo.png';

  static const Duration defaultTrackingInterval = Duration(seconds: 3);
  static const Duration mockApiLatency = Duration(milliseconds: 450);
  static const int maxRetryAttempts = 5;
  static const Duration baseRetryBackoff = Duration(seconds: 2);
}
