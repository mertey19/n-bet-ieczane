import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/connectivity_providers.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../core/widgets/freshness_label.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../providers/pharmacy_providers.dart';

/// Ana ekran üst bölümü: seçili bölge, tarih, son güncelleme ve yenileme.
class NearbyHeader extends ConsumerWidget {
  const NearbyHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final region = ref.watch(regionControllerProvider);
    final locationState = ref.watch(locationControllerProvider);
    final result = ref.watch(dutyPharmaciesProvider).valueOrNull;

    final dateText = DateFormat.yMMMMEEEEd(
      l10n.localeName,
    ).format(DateTime.now());
    final regionText = region == null
        ? l10n.selectRegionCta
        : region.district == null
        ? region.city
        : '${region.city} / ${region.district}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 10, 14),
            // Clinical Precision hero kartı: koyu medikal kırmızı degrade,
            // beyaz içerik, yarı saydam bölge seçici (stitch ana ekran).
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.brand, AppColors.brandDeep],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.brand.withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => context.push(AppRoutes.regionPicker),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    region?.source.name == 'gps'
                                        ? Icons.my_location_rounded
                                        : Icons.location_city_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    regionText,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.expand_more_rounded,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: l10n.refreshTooltip,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: locationState.isLocating
                          ? null
                          : () async {
                              await ref
                                  .read(locationControllerProvider.notifier)
                                  .refresh();
                              await ref
                                  .read(dutyPharmaciesProvider.notifier)
                                  .refresh();
                            },
                      icon: locationState.isLocating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            dateText,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (result != null)
                        // Kırmızı zeminde okunabilirlik: etiket yarı saydam
                        // beyaz hap içinde kendi durum renkleriyle görünür.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FreshnessLabel(timestamp: result.fetchedAt),
                        ),
                      if (result?.isDemo ?? false)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white38),
                          ),
                          child: Text(
                            l10n.demoDataBadge,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const _StatusBanners(),
      ],
    );
  }
}

/// Çevrimdışı, bayat veri ve konum sorunu şeritleri.
class _StatusBanners extends ConsumerWidget {
  const _StatusBanners();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantic = theme.semantic;
    final isOnline = ref.watch(isOnlineProvider);
    final result = ref.watch(dutyPharmaciesProvider).valueOrNull;
    final locationState = ref.watch(locationControllerProvider);
    final region = ref.watch(regionControllerProvider);

    final banners = <Widget>[];
    final coverageCity = AppConfig.dataCoverageCity;
    if (coverageCity != null && region != null && region.city != coverageCity) {
      banners.add(
        InfoBanner(
          icon: Icons.location_city_rounded,
          message: l10n.dataCoverageCityOnly(coverageCity),
          background: theme.colorScheme.secondaryContainer,
          foreground: theme.colorScheme.onSecondaryContainer,
          actionLabel: l10n.changeRegion,
          onAction: () => context.push(AppRoutes.regionPicker),
        ),
      );
    }
    if (!isOnline) {
      banners.add(
        InfoBanner(
          icon: Icons.wifi_off_rounded,
          message: l10n.offlineBanner,
          background: theme.colorScheme.errorContainer,
          foreground: theme.colorScheme.onErrorContainer,
        ),
      );
    }
    if (result != null && result.fromCache && result.isStale) {
      banners.add(
        InfoBanner(
          icon: Icons.history_rounded,
          message: l10n.staleDataWarning(
            DateFormat.Hm(l10n.localeName).format(result.fetchedAt),
          ),
          background: semantic.warning.withValues(alpha: 0.15),
          foreground: semantic.warning,
        ),
      );
    }

    // Elle seçilen bölge, gerçek konumdan olağan dışı uzaktaysa bilgilendir;
    // seçim otomatik değiştirilmez, kullanıcı isterse konumuna döner.
    final mismatch = ref.watch(regionMismatchProvider);
    if (mismatch != null) {
      banners.add(
        InfoBanner(
          icon: Icons.social_distance_rounded,
          message: l10n.regionMismatchBanner(
            formatDistance(mismatch.distanceMeters, locale: l10n.localeName),
          ),
          background: theme.colorScheme.secondaryContainer,
          foreground: theme.colorScheme.onSecondaryContainer,
          actionLabel: l10n.regionFollowLocation,
          onAction: () =>
              ref.read(regionControllerProvider.notifier).followGps(),
        ),
      );
    }

    final locationIssue = switch (locationState.status) {
      LocationFlowStatus.denied => l10n.locationDeniedBanner,
      LocationFlowStatus.deniedForever => l10n.locationDeniedForeverBanner,
      LocationFlowStatus.serviceDisabled => l10n.locationServiceOffBanner,
      LocationFlowStatus.failed => l10n.locationFailedBanner,
      _ => null,
    };
    if (locationIssue != null) {
      banners.add(
        InfoBanner(
          icon: Icons.location_off_rounded,
          message: locationIssue,
          background: theme.colorScheme.surfaceContainerHighest,
          foreground: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Column(children: banners);
  }
}
