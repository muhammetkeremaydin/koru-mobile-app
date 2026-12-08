import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/format/dates.dart';

void main() {
  final now = DateTime(2026, 11, 29, 21, 30);

  test('day and time in Turkish', () {
    final d = DateTime(2026, 12, 6, 19);
    expect(formatDay(d), '6 Aralık Pazar');
    expect(formatTime(d), '19:00');
    expect(formatShortDate(d), '6 Ara 2026');
    expect(formatShortMonth(DateTime(2026, 2, 1)), 'Şub');
    expect(formatMonthYear(DateTime(2026, 10, 3)), 'Ekim 2026');
  });

  test('relative days count calendar days, not hours', () {
    expect(relativeDay(DateTime(2026, 11, 29, 8), now), 'Bugün');
    expect(relativeDay(DateTime(2026, 11, 30, 1), now), 'Yarın');
    expect(relativeDay(DateTime(2026, 11, 28, 23), now), 'Dün');
    expect(relativeDay(DateTime(2026, 12, 6, 19), now), '7 gün sonra');
    expect(relativeDay(DateTime(2026, 11, 17), now), '12 gün önce');
  });
}
