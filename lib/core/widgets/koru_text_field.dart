import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';

/// Labelled text field in the Notebook style: label above, ink outline,
/// optional leading icon.
class KoruTextField extends StatelessWidget {
  const KoruTextField({
    super.key,
    this.label,
    this.hint,
    this.icon,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.onChanged,
    this.errorText,
    this.textInputAction,
  });

  final String? label;
  final String? hint;
  final IconData? icon;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final String? errorText;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(4)),
          borderSide: BorderSide(color: color, width: width),
        );
    final l = label;
    final i = icon;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (l != null) ...[
          Text(l, style: text.labelMedium?.copyWith(color: c.muted)),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          onChanged: onChanged,
          textInputAction: textInputAction,
          style: text.bodyLarge,
          cursorColor: c.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: text.bodyLarge?.copyWith(color: c.muted),
            errorText: errorText,
            filled: true,
            fillColor: c.surface,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            prefixIcon: i == null ? null : Icon(i, color: c.muted),
            border: border(c.ink, 1.2),
            enabledBorder: border(c.ink, 1.2),
            focusedBorder: border(c.primary, 2),
            errorBorder: border(c.danger, 1.5),
            focusedErrorBorder: border(c.danger, 2),
          ),
        ),
      ],
    );
  }
}
