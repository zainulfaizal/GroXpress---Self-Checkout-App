// lib/services/auth_storage.dart

import 'package:shared_preferences/shared_preferences.dart';

/// AuthStorage handles local storage for logged-in user data.
/// After successful login, Laravel returns a token and user details.
/// This file saves the token, role, user ID, name, and email locally.
/// The app can then remember the user without asking them to log in again every time the app opens.
/// The saved token is also used for protected API requests.
class AuthStorage {
  // SharedPreferences keys used to save authentication data locally.
  // Prefix `gx_` means GroXpress, so the keys are easier to identify.
  static const _kToken = 'gx_token';
  static const _kRole = 'gx_role';
  static const _kUserId = 'gx_user_id';
  static const _kName = 'gx_name';
  static const _kEmail = 'gx_email';

  /// Normalizes the user role before saving or checking it.
  /// Example:
  /// `Admin`, ` admin `, and `ADMIN` all become `admin`.
  static String _normRole(String role) => role.trim().toLowerCase();

  /// Saves authentication data after login or registration.
  /// The token is saved so future API requests can include it.
  /// The role is saved so the app knows whether to show customer screens or admin screens.
  /// User details are saved for profile and display purposes.
  static Future<void> saveAuth({
    required String token,
    required String role,
    required int userId,
    required String name,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token.trim());
    await prefs.setString(_kRole, _normRole(role));
    await prefs.setInt(_kUserId, userId);
    await prefs.setString(_kName, name);
    await prefs.setString(_kEmail, email);
  }

  /// Gets the saved API token.
  /// This token is attached as:
  /// `Authorization: Bearer <token>`
  /// when the app calls protected Laravel endpoints.
  static Future<String?> token() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString(_kToken);
    if (t == null || t.trim().isEmpty) return null;
    return t.trim();
  }

  /// Gets the saved user role.
  /// This helps the app separate customer and admin navigation.
  static Future<String?> role() async {
    final prefs = await SharedPreferences.getInstance();
    final r = prefs.getString(_kRole);
    if (r == null || r.trim().isEmpty) return null;
    return _normRole(r);
  }

  /// Gets the saved user ID.
  /// The user ID is needed for user-specific requests such as order history.
  static Future<int?> userId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kUserId);
  }

  /// Gets the saved user's name.
  static Future<String?> name() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kName);
  }

  /// Gets the saved user's email.
  static Future<String?> email() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kEmail);
  }

  /// Clears all saved authentication data.
  /// This is used during logout.
  /// Removing the token means the user must log in again to access protected screens.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kRole);
    await prefs.remove(_kUserId);
    await prefs.remove(_kName);
    await prefs.remove(_kEmail);
  }
}