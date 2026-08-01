import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/error_localizer.dart';
import '../../../../core/widgets/freshness_label.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../../pharmacies/presentation/providers/pharmacy_providers.dart';
import '../../../pharmacies/presentation/widgets/data_notice.dart';

/// Ayarlar > Veri Durumu bölümü.
///
/// Geliştirici olmayan kullanıcıların anlayacağı dille aktif kaynak, son
/// güncelleme/doğrulama, önbellek ve demo durumu ile son hatayı gösterir.
/// Production'da gizli değer veya iç URL GÖSTERİLMEZ; development'ta isteğe
/// bağlı teknik detay paneli açılır.
class DataStatusSection extends ConsumerWidget {
  const DataStatusSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final resultAsync = ref.watch(dutyPharmaciesProvider);
    final result = resultAsync.valueOrNull;
    final region = ref.watch(regionControllerProvider);

    final sourceLabel = switch (AppConfig.dutyDataSource) {
      DutyDataSourceKind.mock => l10n.dataSourceMock,
      DutyDataSourceKind.supabase => l10n.dataSourceSupabase,
      DutyDataSourceKind.remote => l10n.dataSourceRemote,
      DutyDataSourceKind.izmirOpenApi => l10n.dataSourceIzmirOpenApi,
    };

    DateTime? lastVerified;
    if (result != null) {
      for (final pharmacy in result.pharmacies) {
        final verifiedAt = pharmacy.lastVerifiedAt;
        if (verifiedAt != null &&
            (lastVerified == null || verifiedAt.isAfter(lastVerified))) {
          lastVerified = verifiedAt;
        }
      }
    }

    final cacheLabel = result == null
        ? l10n.dataStatusNoData
        : !result.fromCache
        ? l10n.dataStatusCacheLive
        : result.isStale
        ? l10n.dataStatusCacheStale
        : l10n.dataStatusCacheFresh;

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: Text(l10n.dataStatusSource),
            subtitle: Text(sourceLabel),
            trailing: (result?.isDemo ?? AppConfig.isDemoData)
                ? Chip(
                    label: Text(l10n.demoDataBadge),
                    visualDensity: VisualDensity.compact,
                  )
                : null,
          ),
          if (AppConfig.isStaging)
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: Text(l10n.dataStatusEnvironment),
              subtitle: Text(l10n.stagingEnvironmentNotice),
              trailing: Chip(
                label: Text(l10n.stagingBadge),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ListTile(
            leading: const Icon(Icons.update_rounded),
            title: Text(l10n.dataStatusLastUpdate),
            subtitle: result == null
                ? Text(l10n.dataStatusNoData)
                : FreshnessLabel(timestamp: result.fetchedAt),
          ),
          ListTile(
            leading: const Icon(Icons.verified_outlined),
            title: Text(l10n.dataStatusLastVerified),
            subtitle: Text(
              lastVerified == null
                  ? l10n.freshnessUnknown
                  : relativeAgeText(
                      l10n,
                      DateTime.now().difference(lastVerified),
                    ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.save_outlined),
            title: Text(l10n.dataStatusCache),
            subtitle: Text(cacheLabel),
          ),
          ListTile(
            leading: const Icon(Icons.location_city_rounded),
            title: Text(l10n.dataStatusRegion),
            subtitle: Text(
              region == null
                  ? l10n.selectRegionCta
                  : region.district == null
                  ? region.city
                  : '${region.city} / ${region.district}',
            ),
          ),
          if (resultAsync.hasError)
            ListTile(
              leading: Icon(
                Icons.error_outline_rounded,
                color: theme.colorScheme.error,
              ),
              title: Text(l10n.dataStatusLastError),
              subtitle: Text(localizedErrorMessage(l10n, resultAsync.error!)),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: resultAsync.isLoading
                    ? null
                    : () => ref.read(dutyPharmaciesProvider.notifier).refresh(),
                icon: resultAsync.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
                label: Text(l10n.dataStatusRefresh),
              ),
            ),
          ),
          if (!AppConfig.isProduction)
            ExpansionTile(
              leading: const Icon(Icons.developer_mode_rounded),
              title: Text(l10n.dataStatusDevDetails),
              children: [
                ListTile(
                  dense: true,
                  title: const Text('environment'),
                  subtitle: Text(AppConfig.environment.name),
                ),
                ListTile(
                  dense: true,
                  title: const Text('dataSource'),
                  subtitle: Text(AppConfig.dutyDataSource.name),
                ),
                ListTile(
                  dense: true,
                  title: const Text('fetchedAt / fromCache / isStale'),
                  subtitle: Text(
                    result == null
                        ? '-'
                        : '${result.fetchedAt.toIso8601String()} / '
                              '${result.fromCache} / ${result.isStale}',
                  ),
                ),
                ListTile(
                  dense: true,
                  title: const Text('kayıt sayısı'),
                  subtitle: Text('${result?.pharmacies.length ?? 0}'),
                ),
                ListTile(
                  dense: true,
                  title: const Text('kaynak etiketi (ilk kayıt)'),
                  subtitle: Text(
                    result == null || result.pharmacies.isEmpty
                        ? '-'
                        : sourceDisplayName(
                            l10n,
                            result.pharmacies.first.source,
                          ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
