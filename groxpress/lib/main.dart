// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'features/auth/screens/auth_gate.dart';

/// Main entry point of the GroXpress Flutter application.
/// This is the first function that runs when the app starts.
/// It initializes Flutter, locks the app to portrait mode, and launches the main GroXpress app widget.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock the whole app to portrait mode only.
  // This prevents the UI from breaking or becoming messy when the phone rotates.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const GroXpressApp());
}

/// Root widget of the GroXpress app.
/// This widget creates the main MaterialApp.
/// `AuthGate` is used as the first screen so the app can decide whether to show login, customer pages, or admin pages.
class GroXpressApp extends StatelessWidget {
  const GroXpressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Removes the red debug banner during presentation/demo.
      debugShowCheckedModeBanner: false,

      // App name shown by Flutter internally.
      title: 'GroXpress',

      // AuthGate checks saved login data and controls the first navigation flow.
      home: const AuthGate(),
    );
  }
}