/// Average rating with a Turkish decimal comma: 8.14 -> "8,1", null -> "–".
String formatRating(double? value) =>
    value == null ? '–' : value.toStringAsFixed(1).replaceAll('.', ',');
