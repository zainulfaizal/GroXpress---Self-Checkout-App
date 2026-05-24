import 'package:flutter/material.dart';
import 'app_colors.dart';

/// AppTheme defines the global visual style for GroXpress.
/// `AppColors` stores the colour values.
/// `AppTheme` applies those colours to Flutter widgets globally.
///  This helps keep input fields, cards, app bars, and backgrounds consistent across the whole app.
class AppTheme {
  /// Creates the default light theme for the app.
  /// This theme controls common UI components such as:
  /// screen background
  /// app bar style
  /// card shape and border
  /// text field border and focus colour
  static ThemeData light() {
    return ThemeData(
      // Enables Material 3 styling for a modern Flutter UI.
      useMaterial3: true,

      // Generates a colour scheme based on GroXpress primary green.
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),

      // Default background colour for screens.
      scaffoldBackgroundColor: AppColors.bg,

      // Global AppBar style.
      // The app bar is transparent with no shadow, giving a cleaner UI.
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),

      // Global Card style
      // Cards use white background.
      // Rounded corners make the UI softer.
      // Border separates the card from the background.
      // IMPORTANT:
      // This project uses CardThemeData because of the Flutter version.
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),

      // Global TextField/InputDecoration style.
      // This controls the default design of input fields.
      // Normal border uses AppColors.border.
      // When the user taps the field, the focused border becomes green.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }

  /// Reusable green header decoration.
  /// This is used when a screen needs a branded GroXpress green header.
  /// It uses a gradient from dark green to primary green.
  /// The bottom corners are rounded to make the screen look modern.
  static BoxDecoration greenHeader() {
    return const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primaryDark, AppColors.primary],
      ),
      borderRadius: BorderRadius.only(
        bottomLeft: Radius.circular(22),
        bottomRight: Radius.circular(22),
      ),
    );
  }
}