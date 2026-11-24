import 'package:flutter/material.dart';

import 'highlight_label.dart';
import 'notebook_paper.dart';

/// Body of a screen whose real content arrives in a later step: the screen
/// number and name from the design, one line about what will be here, and
/// the buttons that already navigate.
class ScreenPlaceholder extends StatelessWidget {
  const ScreenPlaceholder({
    super.key,
    required this.label,
    required this.title,
    required this.description,
    this.actions = const [],
  });

  /// "03 · Ana sayfa"
  final String label;
  final String title;
  final String description;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return NotebookPaper(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: HighlightLabel(label),
          ),
          const SizedBox(height: 12),
          Text(title, style: text.headlineMedium),
          const SizedBox(height: 8),
          Text(description, style: text.bodyLarge),
          for (final action in actions) ...[
            const SizedBox(height: 14),
            action,
          ],
        ],
      ),
    );
  }
}
