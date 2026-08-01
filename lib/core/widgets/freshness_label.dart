import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../config/app_config.dart';
import '../theme/app_theme.dart';
import '../utils/data_freshness.dart';

/// Yaşı insan okunur metne çevirir ("az önce", "12 dakika önce").
String relativeAgeText(AppLocalizations l10n, Duration age) {
  final relative = relativeAge(age);
  return switch (relative.unit) {
    RelativeUnit.justNow => l10n.relativeJustNow,
    RelativeUnit.minutes => l10n.relativeMinutesAgo(relative.value),
    RelativeUnit.hours => l10n.relativeHoursAgo(relative.value),
    RelativeUnit.days => l10n.relativeDaysAgo(relative.value),
  };
}

/// Verinin güncellik durumunu ikon + metinle gösteren etiket.
///
/// Durum yalnızca renkle anlatılmaz; ikon ve metin her durumda değişir.
class FreshnessLabel extends StatelessWidget {
  const FreshnessLabel({super.key, required this.timestamp, this.now});

  /// Verinin alındığı/kaydedildiği an.
  final DateTime? timestamp;

  /// Testlerde sabitlenebilir saat.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantic = theme.semantic;
    final current = now ?? DateTime.now();
    final age = timestamp == null ? null : current.difference(timestamp!);
    final freshness = freshnessForAge(
      age,
      thresholds: AppConfig.freshnessThresholds,
    );

    final (IconData icon, Color color, String text) = switch (freshness) {
      DataFreshness.fresh => (
        Icons.check_circle_outline_rounded,
        semantic.duty,
        l10n.updatedRelative(relativeAgeText(l10n, age!)),
      ),
      DataFreshness.aging => (
        Icons.schedule_rounded,
        theme.colorScheme.onSurfaceVariant,
        l10n.updatedRelative(relativeAgeText(l10n, age!)),
      ),
      DataFreshness.stale => (
        Icons.warning_amber_rounded,
        semantic.warning,
        l10n.updatedRelativeStale(relativeAgeText(l10n, age!)),
      ),
      DataFreshness.unknown => (
        Icons.help_outline_rounded,
        theme.colorScheme.outline,
        l10n.freshnessUnknown,
      ),
    };

    return Semantics(
      label: text,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
