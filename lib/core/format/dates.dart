/// Turkish date labels without pulling in the intl package.
library;

const List<String> kMonths = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

const List<String> kWeekdays = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// "14 Kasım Cuma"
String formatDay(DateTime d) =>
    '${d.day} ${kMonths[d.month - 1]} ${kWeekdays[d.weekday - 1]}';

/// "14 Kas 2026"
String formatShortDate(DateTime d) =>
    '${d.day} ${kMonths[d.month - 1].substring(0, 3)} ${d.year}';

/// "Ekim 2026" (month pickers: when a book was finished)
String formatMonthYear(DateTime d) => '${kMonths[d.month - 1]} ${d.year}';

/// "Kas" (for the date column of a list row)
String formatShortMonth(DateTime d) => kMonths[d.month - 1].substring(0, 3);

/// "19:00"
String formatTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// "Bugün", "Yarın", "3 gün sonra", "Dün", "12 gün önce".
/// Compares calendar days, so a meeting tonight is "Bugün" all day.
String relativeDay(DateTime d, DateTime now) {
  final days = DateTime.utc(d.year, d.month, d.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
  if (days == 0) return 'Bugün';
  if (days == 1) return 'Yarın';
  if (days == -1) return 'Dün';
  return days > 0 ? '$days gün sonra' : '${-days} gün önce';
}
