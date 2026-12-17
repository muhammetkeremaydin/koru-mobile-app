import 'package:flutter/material.dart';

import 'book_cover.dart';

/// Book cover from a URL (Open Library covers), with the drawn [BookCover]
/// while it loads, when it fails (offline) and when there is no URL.
class BookThumb extends StatelessWidget {
  const BookThumb({
    super.key,
    this.url,
    this.title,
    this.width = 52,
    this.height = 76,
    this.semanticLabel,
  });

  final String? url;

  /// Picks the cloth colour of the drawn cover and is written on it.
  final String? title;
  final double width;
  final double height;

  /// Book title for screen readers; null = decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null) {
      return BookCover(
        title: title,
        width: width,
        height: height,
        semanticLabel: semanticLabel,
      );
    }
    final placeholder = BookCover(title: title, width: width, height: height);
    final image = ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(3)),
      child: Image.network(
        u,
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
        errorBuilder: (context, error, stack) => placeholder,
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: image)
        : Semantics(
            image: true,
            label: label,
            child: ExcludeSemantics(child: image),
          );
  }
}
