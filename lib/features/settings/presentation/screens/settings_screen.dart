import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/widgets/brand_app_bar.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/services/local_cache_service.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../../favorites/presentation/providers/favorites_providers.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';
import '../../../pharmacies/presentation/providers/pharmacy_providers.dart';
import '../providers/theme_providers.dart';
import '../widgets/data_status_section.dart';

/// Ayarlar: görünüm, bölge, bildirim tercihleri, veri ve hakkında.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final region = ref.watch(regionControllerProvider);
    final favoriteCount = ref.watch(favoritesProvider).length;
    final notificationSettings = ref.watch(notificationSettingsProvider);

    String themeLabel(ThemeMode mode) => switch (mode) {
      ThemeMode.system => l10n.themeSystem,
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
    };

    final dataSourceLabel = switch (AppConfig.dutyDataSource) {
      DutyDataSourceKind.mock => l10n.dataSourceMock,
      DutyDataSourceKind.supabase => l10n.dataSourceSupabase,
      DutyDataSourceKind.remote => l10n.dataSourceRemote,
      DutyDataSourceKind.izmirOpenApi => l10n.dataSourceIzmirOpenApi,
    };

    return Scaffold(
      appBar: AppBar(
        title: const BrandAppBarTitle(),
        actions: const [ThemeModeButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 104),
        children: [
          _SettingsSummary(
            favoriteCount: favoriteCount,
            regionLabel: region == null
                ? l10n.selectRegionCta
                : region.district ?? region.city,
          ),
          const SizedBox(height: 28),
          _SectionTitle(title: l10n.settingsAppearance),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: themeMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).select(value);
                }
              },
              child: Column(
                children: [
                  for (final mode in ThemeMode.values)
                    RadioListTile<ThemeMode>(
                      value: mode,
                      title: Text(themeLabel(mode)),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(title: l10n.settingsRegion),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_city_rounded),
              title: Text(
                region == null
                    ? l10n.selectRegionCta
                    : region.district == null
                    ? region.city
                    : '${region.city} / ${region.district}',
              ),
              subtitle: Text(l10n.settingsChangeRegion),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(AppRoutes.regionPicker),
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(title: l10n.settingsNotifications),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    l10n.notificationsComingSoon,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                SwitchListTile(
                  value: notificationSettings.dutyChangesInFavoriteRegion,
                  onChanged: (value) => ref
                      .read(notificationSettingsProvider.notifier)
                      .update(
                        notificationSettings.copyWith(
                          dutyChangesInFavoriteRegion: value,
                        ),
                      ),
                  title: Text(l10n.notifDutyChanges),
                ),
                SwitchListTile(
                  value: notificationSettings.dataUpdates,
                  onChanged: (value) => ref
                      .read(notificationSettingsProvider.notifier)
                      .update(
                        notificationSettings.copyWith(dataUpdates: value),
                      ),
                  title: Text(l10n.notifDataUpdates),
                ),
                SwitchListTile(
                  value: notificationSettings.criticalAnnouncements,
                  onChanged: (value) => ref
                      .read(notificationSettingsProvider.notifier)
                      .update(
                        notificationSettings.copyWith(
                          criticalAnnouncements: value,
                        ),
                      ),
                  title: Text(l10n.notifCritical),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(title: l10n.dataStatusTitle),
          const DataStatusSection(),
          const SizedBox(height: 16),
          _SectionTitle(title: l10n.settingsData),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.cloud_outlined),
                  title: Text(l10n.settingsDataSource),
                  subtitle: Text(dataSourceLabel),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: Text(l10n.settingsClearCache),
                  onTap: () => _confirmClearCache(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionTitle(title: l10n.settingsAbout),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.local_pharmacy_outlined),
                  title: Text(AppConfig.appDisplayName),
                  subtitle: Text(l10n.settingsVersion(AppConfig.appVersion)),
                ),
                // Yayımlanmış politika adresi yapılandırıldıysa tıklanabilir
                // bağlantı; PRIVACY_POLICY_URL boşken sahte link gösterilmez.
                if (AppConfig.privacyPolicyUrl.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l10n.privacyPolicyLinkTitle),
                    subtitle: Text(l10n.privacyPolicyLinkSubtitle),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => launchUrl(
                      Uri.parse(AppConfig.privacyPolicyUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: Text(
                    l10n.privacyNote,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearCache(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsClearCache),
        content: Text(l10n.settingsClearCacheConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(localCacheServiceProvider).clear();
    ref.invalidate(dutyPharmaciesProvider);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.settingsCacheCleared)));
  }
}

class _SettingsSummary extends StatelessWidget {
  const _SettingsSummary({
    required this.favoriteCount,
    required this.regionLabel,
  });

  final int favoriteCount;
  final String regionLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          width: 86,
          height: 86,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            shape: BoxShape.circle,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 14),
        Text(l10n.settingsTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 3),
        Text(
          AppConfig.appDisplayName,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: l10n.favoritesTitle,
                value: favoriteCount.toString(),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _StatCard(label: l10n.settingsRegion, value: regionLabel),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 104,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Clinical Precision bölüm etiketi: küçük, aralıklı BÜYÜK HARF gri metin
    // (stitch profil/ayarlar ekranı). Türkçe'de i->İ dönüşümü için yerel
    // dile duyarlı büyütme kullanılır; diğer dillerde standart büyütme.
    final isTurkish = Localizations.localeOf(context).languageCode == 'tr';
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
      child: Text(
        isTurkish ? toUpperCaseTr(title) : title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}
