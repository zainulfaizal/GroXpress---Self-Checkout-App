import 'package:flutter/material.dart';

class GxPage extends StatelessWidget {
  final Widget child;

  // Your current shell config
  static const double _bottomBarBaseHeight = 72;
  static const double _fabSize = 60;

  const GxPage({super.key, required this.child});

  double _bottomSpace(BuildContext context) {
    final inset = MediaQuery.of(context).padding.bottom;

    // Perfect balance formula:
    // BottomBar + safe area + small FAB overlap + tight spacing
    return _bottomBarBaseHeight +
        inset +
        (_fabSize * 0.25) +
        12;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: true,
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, _bottomSpace(context)),
        child: child,
      ),
    );
  }
}
