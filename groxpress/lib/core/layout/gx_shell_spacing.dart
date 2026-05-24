import 'package:flutter/material.dart';

class GxShellSpacing {
  // Must match your CustomerShell FAB size
  static const double fabSize = 60;

  /// Bottom reserved padding so content (Logout / Checkout) never hides behind
  /// BottomAppBar + center FAB, while still looking tight & aesthetic.
  static double bottomReserved(BuildContext context) {
    final inset = MediaQuery.of(context).padding.bottom;

    // Bottom bar is always kBottomNavigationBarHeight now (56)
    return kBottomNavigationBarHeight + inset + (fabSize * 0.25) + 12;
  }

}
