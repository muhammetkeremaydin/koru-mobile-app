import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/koru_colors.dart';
import '../theme/theme_controller.dart';
import 'highlight_label.dart';

/// Top bar of the design: "Koru" (or the screen name) with the club name
/// next to it, an ink rule underneath and the light/dark switch.
/// A back arrow appears by itself when the screen can go back; full-screen
/// forms pass a [CloseButton] as [leading] (the ✕ of the design).
class KoruAppBar extends StatelessWidget implements PreferredSizeWidget {
  const KoruAppBar({
    super.key,
    this.title = 'Koru',
    this.subtitle,
    this.showThemeToggle = true,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final bool showThemeToggle;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = subtitle;
    return AppBar(
      leading: leading,
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: title, style: text.titleLarge),
            if (sub != null)
              TextSpan(
                text: '  ·  $sub',
                style: text.labelMedium?.copyWith(color: c.muted),
              ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (showThemeToggle)
          IconButton(
            tooltip: isDark ? 'Açık tema' : 'Koyu tema',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () => context
                .read<ThemeController>()
                .setMode(isDark ? ThemeMode.light : ThemeMode.dark),
          ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(2),
        child: InkRule(),
      ),
    );
  }
}
