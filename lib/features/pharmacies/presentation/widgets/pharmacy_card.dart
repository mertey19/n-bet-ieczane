import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/error_localizer.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/services/launcher_service.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../core/utils/duty_time_utils.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/pharmacy.dart';
import '../providers/pharmacy_providers.dart';
import 'data_notice.dart';
import 'duty_badge.dart';

/// Liste ve favori ekranlarında kullanılan, referanslardaki kompakt eczane kartı.
class PharmacyCard extends ConsumerWidget {
  const PharmacyCard({super.key, required this.item, this.now});

  final PharmacyWithDistance item;

  /// Testlerde sabitlenebilir saat.
  final DateTime? now;

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await action();
    } on Object catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(localizedErrorMessage(l10n, error))),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final launcher = ref.watch(launcherServiceProvider);
    final pharmacy = item.pharmacy;
    final dutyWindow =
        '${l10n.dutyHoursLabel}: '
        '${formatDutyWindow(pharmacy.duty.start, pharmacy.duty.end, locale: l10n.localeName)}';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.pharmacyDetail(pharmacy.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pharmacy.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DutyBadge(pharmacy: pharmacy, now: now),
                      ],
                    ),
                  ),
                  FavoriteButton(pharmacy: pharmacy),
                ],
              ),
              const SizedBox(height: 14),
              _InfoRow(
                icon: Icons.location_on_outlined,
                text: pharmacy.address,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  if (item.distanceMeters != null)
                    _MetaText(
                      icon: Icons.directions_walk_rounded,
                      text: l10n.distanceApprox(
                        formatDistance(
                          item.distanceMeters!,
                          locale: l10n.localeName,
                        ),
                      ),
                    ),
                  if (item.travelDuration != null)
                    _MetaText(
                      icon: Icons.schedule_rounded,
                      text: l10n.travelDurationMinutes(
                        item.travelDuration!.inMinutes,
                      ),
                    ),
                  _MetaText(
                    icon: Icons.phone_outlined,
                    text: formatPhoneNumber(pharmacy.phone),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _MetaText(icon: Icons.access_time_rounded, text: dutyWindow),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () {
                        showDataNoticeIfNeeded(context, ref);
                        _run(
                          context,
                          () => launcher.openDirections(
                            latitude: pharmacy.location.latitude,
                            longitude: pharmacy.location.longitude,
                            label: pharmacy.name,
                            address: pharmacy.address,
                          ),
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 19),
                      label: Text(l10n.directions),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                      ),
                      onPressed: () {
                        showDataNoticeIfNeeded(context, ref);
                        _run(context, () => launcher.callPhone(pharmacy.phone));
                      },
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: Text(l10n.call),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.showOnMap,
                    icon: const Icon(Icons.map_outlined),
                    onPressed: () {
                      ref
                          .read(selectedPharmacyIdProvider.notifier)
                          .select(pharmacy.id);
                      context.go(AppRoutes.map);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
