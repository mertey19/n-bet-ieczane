import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/pharmacy.dart';

/// Eczanenin nöbet durumunu renk + ikon + metinle gösteren rozet.
///
/// Durum yalnızca renkle anlatılmaz; ikon ve metin de değişir (erişilebilirlik).
class DutyBadge extends StatelessWidget {
  const DutyBadge({
    super.key,
    required this.pharmacy,
    this.now,
    this.large = false,
  });

  final Pharmacy pharmacy;

  /// Testlerde sabitlenebilir saat; verilmezse gerçek zaman kullanılır.
  final DateTime? now;

  final bool large;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final semantic = Theme.of(context).semantic;
    final scheme = Theme.of(context).colorScheme;
    final current = now ?? DateTime.now();

    // Clinical Precision: durum pill'leri %10-12 saydam durum rengi zemin +
    // yüksek kontrastlı metin ve öncü durum noktası kullanır.
    final (
      String label,
      IconData icon,
      Color background,
      Color foreground,
    ) = pharmacy.isOnDutyAt(current)
        ? (
            l10n.dutyBadgeOnDuty,
            Icons.verified_user_rounded,
            semantic.duty.withValues(alpha: 0.12),
            semantic.duty,
          )
        : pharmacy.isDutyUpcomingAt(current)
        ? (
            l10n.dutyBadgeUpcoming(
              DateFormat.Hm(l10n.localeName).format(pharmacy.duty.start),
            ),
            Icons.schedule_rounded,
            scheme.secondaryContainer,
            scheme.onSecondaryContainer,
          )
        : (
            l10n.dutyBadgeEnded,
            Icons.dark_mode_rounded,
            scheme.surfaceContainerHighest,
            scheme.onSurfaceVariant,
          );

    final textStyle = large
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.labelMedium;
    return Semantics(
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 14 : 10,
          vertical: large ? 8 : 5,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: large ? 8 : 6,
              height: large ? 8 : 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Icon(icon, size: large ? 18 : 13, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: textStyle?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
