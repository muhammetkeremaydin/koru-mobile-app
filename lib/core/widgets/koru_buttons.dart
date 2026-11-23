import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';

/// The one main action of a screen ("Geliyorum", "Kaydet").
class KoruPrimaryButton extends StatelessWidget {
  const KoruPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
  });

  final String label;

  /// null = disabled.
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final i = icon;
    final button = i == null
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(i, size: 18),
            label: Text(label),
          );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Secondary command: ink outline on paper with the yellow offset shadow
/// of the Notebook style.
class KoruOutlinedButton extends StatelessWidget {
  const KoruOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.shadow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final bool shadow;

  static const double shadowOffset = 5;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final i = icon;
    final Widget button = i == null
        ? OutlinedButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(i, size: 18),
            label: Text(label),
          );
    final showShadow = shadow && onPressed != null;
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: c.highlight,
                  offset: const Offset(shadowOffset, shadowOffset),
                ),
              ]
            : null,
      ),
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
    // Room for the shadow so it is not clipped by the parent.
    return Padding(
      padding: EdgeInsets.only(
        right: shadow ? shadowOffset : 0,
        bottom: shadow ? shadowOffset : 0,
      ),
      child: decorated,
    );
  }
}
