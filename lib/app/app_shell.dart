import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/koru_colors.dart';

/// Bottom bar with the four tabs of the design: Ana sayfa, Buluşmalar,
/// Plan, Profil. Tapping the open tab again returns to its first screen.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<(IconData, IconData, String)> tabs = [
    (Icons.menu_book_outlined, Icons.menu_book, 'Ana sayfa'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Buluşmalar'),
    (Icons.explore_outlined, Icons.explore, 'Plan'),
    (Icons.person_outline, Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.ink, width: 2)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          destinations: [
            for (final (icon, selectedIcon, label) in tabs)
              NavigationDestination(
                icon: Icon(icon),
                selectedIcon: Icon(selectedIcon),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}
