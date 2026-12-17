import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../theme/koru_colors.dart';
import '../theme/theme_controller.dart';
import 'highlight_label.dart';
import 'koru_mark.dart';

/// Top bar of the design: the Koru mark with the club name under "Koru"
/// (or only the screen name on forms), an ink rule underneath and the
/// light/dark switch.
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
  Size get preferredSize => const Size.fromHeight(_height + 2);

  static const double _height = 64;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sub = subtitle;
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return AppBar(
      leading: leading,
      toolbarHeight: _height,
      titleSpacing: canPop || leading != null ? 4 : 20,
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      title: sub == null
          ? Text(
              title,
              style: text.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          : Row(
              children: [
                const KoruMark(size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleMedium, maxLines: 1),
                      Text(
                        sub,
                        style: text.labelMedium?.copyWith(color: c.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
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
