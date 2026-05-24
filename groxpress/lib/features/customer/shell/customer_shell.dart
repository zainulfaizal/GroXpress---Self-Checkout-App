import 'package:flutter/material.dart';

import 'package:groxpress/core/theme/app_colors.dart';
import 'package:groxpress/features/customer/home/screens/home_screen.dart';
import 'package:groxpress/features/customer/scan/screens/scan_screen.dart';
import 'package:groxpress/features/customer/cart/screens/cart_screen.dart';
import 'package:groxpress/features/customer/favourites/screens/favourites_screen.dart';
import 'package:groxpress/features/customer/profile/screens/profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  // Order matches bottom nav: Home, Cart, Scan, Fav, Profile
  final List<Widget> _pages = const [
    HomeScreen(),
    CartScreen(),
    ScanScreen(),
    FavouritesScreen(),
    ProfileScreen(),
  ];

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.only(bottom: bottomInset > 0 ? 2 : 0),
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
            height: 76, // ✅ bigger, no overflow even on small screens
            child: Row(
              children: [
                _NavItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  active: _index == 0,
                  onTap: () => _go(0),
                ),
                _NavItem(
                  label: 'Cart',
                  icon: Icons.shopping_cart_outlined,
                  activeIcon: Icons.shopping_cart_rounded,
                  active: _index == 1,
                  onTap: () => _go(1),
                ),
                _ScanNavItem(
                  active: _index == 2,
                  onTap: () => _go(2),
                ),
                _NavItem(
                  label: 'Fav',
                  icon: Icons.favorite_border_rounded,
                  activeIcon: Icons.favorite_rounded,
                  active: _index == 3,
                  onTap: () => _go(3),
                ),
                _NavItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  active: _index == 4,
                  onTap: () => _go(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 10, // ✅ smaller
                  height: 1.0,
                ),
              ),
              // ✅ removed the dot indicator (was causing overflow)
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanNavItem extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;

  const _ScanNavItem({
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = active ? AppColors.primary : const Color(0xFFE9F7EF);
    final iconColor = active ? Colors.white : AppColors.primary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(Icons.qr_code_scanner_rounded, color: iconColor),
              ),
              const SizedBox(height: 4),
              Text(
                'Scan',
                style: TextStyle(
                  color: active ? AppColors.primary : AppColors.subtext,
                  fontWeight: FontWeight.w900,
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