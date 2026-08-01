import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nobetci_eczanem/core/utils/duty_time_utils.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr');
  });

  final start = DateTime(2026, 7, 30, 18);
  final end = DateTime(2026, 7, 31, 8, 30);

  group('isWithinDutyWindow', () {
    test('başlangıç anı dahildir', () {
      expect(isWithinDutyWindow(start: start, end: end, now: start), isTrue);
    });

    test('bitiş anı dahil değildir', () {
      expect(isWithinDutyWindow(start: start, end: end, now: end), isFalse);
    });

    test('pencere içindeki gece saati true döner', () {
      final midnight = DateTime(2026, 7, 31, 2);
      expect(isWithinDutyWindow(start: start, end: end, now: midnight), isTrue);
    });

    test('pencere öncesi false döner', () {
      final before = DateTime(2026, 7, 30, 12);
      expect(isWithinDutyWindow(start: start, end: end, now: before), isFalse);
    });
  });

  group('formatDutyWindow', () {
    test('aynı gün içindeki pencere yalnızca saatlerle yazılır', () {
      final sameDayEnd = DateTime(2026, 7, 30, 23, 59);
      expect(formatDutyWindow(start, sameDayEnd), '18:00 - 23:59');
    });

    test('gün aşan pencereye gün adı eklenir', () {
      final formatted = formatDutyWindow(start, end);
      expect(formatted, startsWith('18:00 - 08:30'));
      expect(formatted, contains('('));
    });
  });

  group('remainingDuty', () {
    test('nöbet sürerken kalan süreyi döner', () {
      final now = DateTime(2026, 7, 31, 6, 30);
      expect(remainingDuty(end: end, now: now), const Duration(hours: 2));
    });

    test('nöbet bittiyse null döner', () {
      final now = DateTime(2026, 7, 31, 9);
      expect(remainingDuty(end: end, now: now), isNull);
    });
  });
}
