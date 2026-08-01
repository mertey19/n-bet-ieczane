/// Verinin güncellik durumu.
enum DataFreshness { fresh, aging, stale, unknown }

/// Freshness eşikleri; değerler [AppConfig] üzerinden yönetilir ve widget
/// içine gömülmez.
class FreshnessThresholds {
  const FreshnessThresholds({
    required this.freshMaxAge,
    required this.agingMaxAge,
  });

  /// Bu yaşa kadar veri "taze" kabul edilir.
  final Duration freshMaxAge;

  /// Bu yaşa kadar "eskimeye başladı"; üzeri "eski" sayılır.
  final Duration agingMaxAge;
}

/// Yaşa göre güncellik durumu hesaplar. Yaş bilinmiyorsa `unknown` döner.
DataFreshness freshnessForAge(
  Duration? age, {
  required FreshnessThresholds thresholds,
}) {
  if (age == null || age.isNegative) return DataFreshness.unknown;
  if (age <= thresholds.freshMaxAge) return DataFreshness.fresh;
  if (age <= thresholds.agingMaxAge) return DataFreshness.aging;
  return DataFreshness.stale;
}

/// Göreli yaş birimi; yerelleştirilmiş metin sunum katmanında seçilir.
enum RelativeUnit { justNow, minutes, hours, days }

/// Yaşı insan okunur birime çevirir ("12 dakika", "3 saat", "2 gün").
({RelativeUnit unit, int value}) relativeAge(Duration age) {
  if (age < const Duration(minutes: 1)) {
    return (unit: RelativeUnit.justNow, value: 0);
  }
  if (age < const Duration(hours: 1)) {
    return (unit: RelativeUnit.minutes, value: age.inMinutes);
  }
  if (age < const Duration(days: 1)) {
    return (unit: RelativeUnit.hours, value: age.inHours);
  }
  return (unit: RelativeUnit.days, value: age.inDays);
}
