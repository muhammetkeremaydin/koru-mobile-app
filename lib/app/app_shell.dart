import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/layout/adaptive.dart';
import '../core/theme/koru_colors.dart';

/// The four tabs of the design: Ana sayfa, Buluşmalar, Plan, Profil.
/// Upright they sit in a bar at the bottom; when the phone is turned
/// sideways they move to a rail on the left, so the screen keeps its
/// little height for the content. Tapping the open tab again returns to
/// its first screen.
///
/// The open screens survive the turn: [navigationShell] has a global key,
/// so it is moved, not rebuilt, when it changes place in the tree.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const List<(IconData, IconData, String)> tabs = [
    (Icons.menu_book_outlined, Icons.menu_book, 'Ana sayfa'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Buluşmalar'),
    (Icons.explore_outlined, Icons.explore, 'Plan'),
    (Icons.person_outline, Icons.person, 'Profil'),
  ];

  void _select(int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final rule = BorderSide(color: c.ink, width: 2);
    if (context.isLandscape) {
      return Scaffold(
        body: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(right: rule),
              ),
              // The notch may be on this side.
              child: SafeArea(
                right: false,
                child: LayoutBuilder(
                  // Very short screens (or large text) scroll the rail
                  // instead of cutting off a tab.
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: navigationShell.currentIndex,
                          onDestinationSelected: _select,
                          destinations: [
                            for (final (icon, selectedIcon, label) in tabs)
                              NavigationRailDestination(
                                icon: Icon(icon),
                                selectedIcon: Icon(selectedIcon),
                                label: Text(label),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeLeft: true,
                child: navigationShell,
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: rule)),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _select,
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
