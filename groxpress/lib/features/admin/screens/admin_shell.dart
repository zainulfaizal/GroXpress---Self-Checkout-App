import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/services/auth_storage.dart';
import 'package:groxpress/features/auth/screens/login_screen.dart';

import 'admin_dashboard_screen.dart';
import 'manage_products_screen.dart';
import 'support_tickets_screen.dart';
import 'verify_qr_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  bool _checkingRole = true;
  bool _allowed = false;

  // Main admin pages shown in the bottom navigation
  final List<Widget> _pages = const [
    AdminDashboardScreen(),
    ManageProductsScreen(),
    SupportTicketsScreen(),
    VerifyQrScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Make sure only admin/staff/manager can enter admin area
    _guardRole();
  }

  // Check whether saved role is allowed to access admin screens
  bool _isStaffRole(String role) {
    final r = role.trim().toLowerCase();
    return r == 'admin' || r == 'staff' || r == 'manager';
  }

  // Protect admin dashboard from normal customer users
  Future<void> _guardRole() async {
    final role = await AuthStorage.role();
    final ok = role != null && _isStaffRole(role);

    if (!mounted) return;
    setState(() {
      _checkingRole = false;
      _allowed = ok;
    });

    if (!ok) {
      await AuthStorage.clear();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (_) => false,
      );
    }
  }

  // Change selected admin page
  void _go(int i) => setState(() => _index = i);

  // Clear saved login data and return to login screen
  Future<void> _logout() async {
    await AuthStorage.clear();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
      (_) => false,
    );
  }

  // Back button returns to dashboard first before exiting
  Future<bool> _onBackPressed() async {
    if (_index != 0) {
      setState(() => _index = 0);
      return false;
    }

    // At dashboard, do not logout. Let Android close/minimize only if user presses back again.
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingRole) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_allowed) {
      return Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: _logout,
            child: const Text('Back to Login'),
          ),
        ),
      );
    }

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _onBackPressed();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Logout',
              onPressed: _logout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: _pages[_index],
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(top: BorderSide(color: AppColors.border)),
              boxShadow: [
                BoxShadow(
                  blurRadius: 18,
                  color: Colors.black.withOpacity(0.06),
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: SizedBox(
              height: 70,
              child: Row(
                children: [
                  _NavItem(
                    label: 'Dashboard',
                    icon: Icons.dashboard_outlined,
                    activeIcon: Icons.dashboard_rounded,
                    active: _index == 0,
                    onTap: () => _go(0),
                  ),
                  _NavItem(
                    label: 'Products',
                    icon: Icons.inventory_2_outlined,
                    activeIcon: Icons.inventory_2_rounded,
                    active: _index == 1,
                    onTap: () => _go(1),
                  ),
                  _NavItem(
                    label: 'Support',
                    icon: Icons.support_agent_outlined,
                    activeIcon: Icons.support_agent_rounded,
                    active: _index == 2,
                    onTap: () => _go(2),
                  ),
                  _NavItem(
                    label: 'Verify',
                    icon: Icons.qr_code_scanner_outlined,
                    activeIcon: Icons.qr_code_scanner_rounded,
                    active: _index == 3,
                    onTap: () => _go(3),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Reusable bottom navigation item for admin pages
class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.subtext;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
