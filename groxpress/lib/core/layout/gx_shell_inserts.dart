import 'package:flutter/material.dart';

class GxShellInsets {
  // BottomAppBar default height
  static const double bottomBarHeight = kBottomNavigationBarHeight; // 56

  // Your center scan button size (FAB)
  static const double scanFabSize = 64;

  // Extra breathing space so buttons don't feel tight
  static const double extra = 16;

  /// Total bottom padding to avoid overlap with BottomAppBar + center FAB
  static double bottomPadding(BuildContext context) {
    final safe = MediaQuery.of(context).padding.bottom;
    // Half of FAB overlaps into body area, so reserve half + bar height
    return bottomBarHeight + (scanFabSize / 2) + safe + extra;
  }
}
