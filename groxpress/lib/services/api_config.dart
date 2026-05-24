// lib/services/api_config.dart

/// ApiConfig centralizes all backend URL settings for GroXpress.
/// Flutter needs to know where the Laravel backend is running.
/// Instead of hardcoding the backend URL in every file, we keep it here.
/// If the WiFi/IP address changes, only this file needs to be updated.
class ApiConfig {
  // Main Laravel API base URL.

  // IMPORTANT:
  // Change only the IP address when your WiFi/network changes.
  // Keep `/api` at the end because Laravel API endpoints are registered
  // inside `routes/api.php`.
  static const String baseUrl = 'http://172.18.85.68:8000/api';

  /// Returns the backend server origin without `/api`.
  /// Example:
  /// `http://192.168.0.84:8000/api`
  /// becomes:
  /// `http://192.168.0.84:8000`
  /// This is useful for loading files such as product images because Laravel
  /// storage images usually use paths like `/storage/products/image.jpg`,
  /// not `/api/storage/products/image.jpg`.
  static String get serverOrigin {
    if (baseUrl.endsWith('/api')) {
      return baseUrl.substring(0, baseUrl.length - 4);
    }
    return baseUrl;
  }

  /// Converts product image paths from the backend into a full usable image URL.
  /// Laravel stores relative image paths such as `/storage/products/milo.jpg`.
  /// Flutter cannot directly display that path unless it becomes a full URL.
  /// This method combines the server origin with the image path.
  /// Example:
  /// `/storage/products/milo.jpg`
  /// becomes:
  /// `http://192.168.0.84:8000/storage/products/milo.jpg`
  /// If the backend already sends a full URL, this method keeps it unchanged.
  static String resolveImageUrl(String? value) {
    final raw = (value ?? '').trim();

    if (raw.isEmpty) {
      return '';
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '$serverOrigin$raw';
    }

    return '$serverOrigin/$raw';
  }
}