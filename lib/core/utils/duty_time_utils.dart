import 'package:intl/intl.dart';

/// Verilen an, nöbet penceresi içinde mi? Bitiş anı dahil değildir.
bool isWithinDutyWindow({
  required DateTime start,
  required DateTime end,
  required DateTime now,
}) {
  return !now.isBefore(start) && now.isBefore(end);
}

/// Nöbet penceresini "18:00 - 08:30" biçiminde yazar. Pencere birden fazla
/// takvim gününe yayılıyorsa bitişe gün adı eklenir: "18:00 - 08:30 (Çar)".
String formatDutyWindow(DateTime start, DateTime end, {String locale = 'tr'}) {
  final timeFormat = DateFormat.Hm(locale);
  final startText = timeFormat.format(start);
  final endText = timeFormat.format(end);
  final sameDay =
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;
  if (sameDay) return '$startText - $endText';
  final dayText = DateFormat.E(locale).format(end);
  return '$startText - $endText ($dayText)';
}

/// Nöbetin bitişine kalan süre; nöbet bittiyse `null`.
Duration? remainingDuty({required DateTime end, required DateTime now}) {
  return end.isAfter(now) ? end.difference(now) : null;
}
