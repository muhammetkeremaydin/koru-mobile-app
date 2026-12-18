import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';
import '../theme/koru_text.dart';

/// "#1F5874" -> Color; falls back to petrol for anything else.
Color colorFromHex(String hex) {
  final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
  return value == null || hex.length != 7
      ? const Color(0xFF1F5874)
      : Color(0xFF000000 | value);
}

/// Overlapping initials of the people coming; new ones slide in.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.people,
    this.size = 32,
    this.max = 5,
  });

  /// (name, "#RRGGBB")
  final List<(String, String)> people;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final shown = people.take(max).toList();
    final more = people.length - shown.length;
    final step = size * 0.72;
    final count = shown.length + (more > 0 ? 1 : 0);
    Widget circle(String label, Color color) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: c.surface, width: 2),
          ),
          child: Text(
            label,
            textScaler: TextScaler.noScaling,
            style: koruStyle(
              KoruFonts.display,
              size * 0.4,
              700,
              height: 1,
              color: Colors.white,
            ),
          ),
        );
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        width: count == 0 ? 0 : size + step * (count - 1),
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (name, color)) in shown.indexed)
              Positioned(
                key: ValueKey(name),
                left: i * step,
                child: circle(
                  name.isEmpty ? '?' : trUpper(name.substring(0, 1)),
                  colorFromHex(color),
                ),
              ),
            if (more > 0)
              Positioned(
                left: shown.length * step,
                child: circle('+$more', c.primary),
              ),
          ],
        ),
      ),
    );
  }
}
