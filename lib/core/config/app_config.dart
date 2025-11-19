class AppConfig {
  // Server URL - Change this to your server's IP address
  // For Android emulator: http://10.0.2.2:8000
  // For physical device: http://YOUR_COMPUTER_IP:8000
  static const String serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'http://192.168.101.33:8000', // Your server IP
  );
  
  static String get uploadEndpoint => '$serverUrl/upload';
  static String get healthEndpoint => '$serverUrl/health';
  
  // Upload settings
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 5);
  static const Duration checkInterval = Duration(minutes: 5);
  
  // Storage keys
  static const String keyServerUrl = 'server_url';
  static const String keyLastPhotoId = 'last_photo_id';
  static const String keyAutoUploadEnabled = 'auto_upload_enabled';
  static const String keyUploadedPhotos = 'uploaded_photos';
}

