import 'package:flutter/material.dart';

/// AppColors stores the main colour palette for GroXpress.
/// This file centralizes the app colours.
/// Instead of changing colours one by one in every screen, we can change the colour here and reuse it across the app.
/// This makes the UI easier to maintain and gives GroXpress a consistent green grocery-style theme.
class AppColors {
  // Main GroXpress brand colour.
  // Used for buttons, highlights, selected navigation items, and active states.
  static const primary = Color(0xFF14B866);

  // Darker version of the primary green.
  // Used for gradients, headers, and stronger emphasis.
  static const primaryDark = Color(0xFF0E8A4A);

  // Main app background colour.
  // This light green-tinted background gives the app a clean grocery feel.
  static const bg = Color(0xFFF4FBF7);

  // Card background colour.
  // Used for product cards, analytics cards, profile cards, and containers.
  static const card = Colors.white;

  // Main text colour.
  // Used for titles and important readable text.
  static const text = Color(0xFF1F2A37);

  // Secondary text colour.
  // Used for subtitles, hints, descriptions, and less important labels.
  static const subtext = Color(0xFF6B7280);

  // Border colour.
  // Used for cards, input fields, dividers, and outlines.
  static const border = Color(0xFFE5E7EB);

  // Danger/error colour.
  // Used for delete buttons, error messages, warnings, or failed status.
  static const danger = Color(0xFFE53935);
}