import 'package:flutter/material.dart';

import 'package:groxpress/services/auth_storage.dart';
import 'package:groxpress/features/admin/screens/admin_shell.dart';
import 'package:groxpress/features/customer/shell/customer_shell.dart';
import 'package:groxpress/features/auth/screens/login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<Widget> _future;

  @override
  void initState() {
    super.initState();

    // Check saved login details when the app first opens
    _future = _resolve();
  }

  Future<Widget> _resolve() async {
    final token = await AuthStorage.token();
    final role = (await AuthStorage.role())?.trim().toLowerCase();

    // If no token is saved, show login page
    if (token == null || token.isEmpty) return LoginScreen();

    // Send admin/staff/manager users to admin dashboard
    if (role == 'admin' || role == 'staff' || role == 'manager') {
      return AdminShell();
    }

    // Normal users go to customer app
    return CustomerShell();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _future,
      builder: (context, snap) {
        // Show loading while checking saved login status
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Show the correct screen after checking token and role
        return snap.data!;
      },
    );
  }
}