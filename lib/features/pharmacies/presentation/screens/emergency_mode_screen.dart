import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/error_localizer.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/services/launcher_service.dart';
import '../../../../core/services/screen_wake_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/data_freshness.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/widgets/info_banner.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/pharmacy.dart';
import '../providers/pharmacy_providers.dart';
import '../widgets/duty_badge.dart';

/// Gece Acil Modu: en yakın üç nöbetçi eczane, büyük yazı ve büyük butonlar.
///
/// Gece ve acil kullanım için koyu tema zorlanır, gereksiz görsel öğeler ve
/// animasyonlar kullanılmaz; arama ve yol tarifi tek elle ulaşılacak biçimde
/// büyütülür. Veri eski veya demo ise belirgin uyarı gösterilir. Ekranın
/// açık kalması [ScreenWakeService] altyapısıyla yönetilir.
class EmergencyModeScreen extends ConsumerStatefulWidget {
  const EmergencyModeScreen({super.key, this.now});

  /// Testlerde sabitlenebilir saat.
  final DateTime? now;

  @override
  ConsumerState<EmergencyModeScreen> createState() =>
      _EmergencyModeScreenState();
}

class _EmergencyModeScreenState extends ConsumerState<EmergencyModeScreen> {
  // dispose sırasında ref güvenle kullanılamayacağı için servis referansı
  // initState'te alınır.
  late final ScreenWakeService _wakeService;

  @override
  void initState() {
    super.initState();
    // Acil kullanımda ekran kapanmasın (gerçek wakelock bağlandığında etkili).
    _wakeService = ref.read(screenWakeServiceProvider);
    _wakeService.setKeepAwake(true);
  }

  @override
  void dispose() {
    _wakeService.setKeepAwake(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = AppTheme.dark();
    return Theme(
      data: darkTheme,
      child: Builder(
        builder: (themedContext) {
          final l10n = AppLocalizations.of(themedContext);
          final itemsAsync = ref.watch(emergencyPharmaciesProvider);
          final result = ref.watch(dutyPharmaciesProvider).valueOrNull;
          final now = widget.now ?? DateTime.now();

          final banners = <Widget>[];
          if (result != null) {
            if (result.isDemo) {
              banners.add(
                InfoBanner(
                  icon: Icons.science_outlined,
                  message: l10n.emergencyDemoWarning,
                  background: darkTheme.colorScheme.tertiaryContainer,
                  foreground: darkTheme.colorScheme.onTertiaryContainer,
                ),
              );
            } else {
              final freshness = freshnessForAge(
                now.difference(result.fetchedAt),
                thresholds: AppConfig.freshnessThresholds,
              );
              if (result.isStale || freshness == DataFreshness.stale) {
                banners.add(
                  InfoBanner(
                    icon: Icons.warning_amber_rounded,
                    message: l10n.emergencyStaleWarning,
                    background: darkTheme.semantic.warning,
                    foreground: Colors.black,
                  ),
                );
              }
            }
          }

          return Scaffold(
            backgroundColor: const Color(0xFF17090B),
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              title: Text(
                l10n.emergencyModeTitle,
                style: darkTheme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              leading: IconButton(
                tooltip: l10n.close,
                iconSize: 32,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => themedContext.pop(),
              ),
            ),
            body: Column(
              children: [
                ...banners,
                Expanded(
                  child: itemsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(color: Colors.white70),
                    ),
                    error: (error, _) => _EmergencyMessage(
                      message: localizedErrorMessage(l10n, error),
                      actionLabel: l10n.selectRegionCta,
                      onAction: () =>
                          themedContext.push(AppRoutes.regionPicker),
                    ),
                    data: (items) {
                      if (items.isEmpty) {
                        // Konum/bölge yoksa hızlı manuel seçim sunulur.
                        return _EmergencyMessage(
                          message: l10n.emergencyEmpty,
                          actionLabel: l10n.changeRegion,
                          onAction: () =>
                              themedContext.push(AppRoutes.regionPicker),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          if (index == items.length) {
                            // Güvenlik notu: her kartta tekrar etmek yerine
                            // liste sonunda tek kez, okunur boyutta.
                            return Semantics(
                              container: true,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Text(
                                  l10n.safetyCallVerify,
                                  textAlign: TextAlign.center,
                                  style: darkTheme.textTheme.bodyMedium
                                      ?.copyWith(color: Colors.white70),
                                ),
                              ),
                            );
                          }
                          return _EmergencyCard(
                            item: items[index],
                            now: widget.now,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmergencyMessage extends StatelessWidget {
  const _EmergencyMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.location_city_rounded),
                  label: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmergencyCard extends ConsumerWidget {
  const _EmergencyCard({required this.item, this.now});

  final PharmacyWithDistance item;
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantic = theme.semantic;
    final launcher = ref.watch(launcherServiceProvider);
    final pharmacy = item.pharmacy;

    Future<void> run(Future<void> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await action();
      } on Object catch (error) {
        messenger.showSnackBar(
          SnackBar(content: Text(localizedErrorMessage(l10n, error))),
        );
      }
    }

    final distanceText = item.distanceMeters == null
        ? null
        : l10n.distanceApprox(
            formatDistance(item.distanceMeters!, locale: l10n.localeName),
          );

    // Büyük text scale'de yan yana butonlar taşmasın diye alt alta geçilir.
    final useColumnActions = MediaQuery.textScalerOf(context).scale(16) > 22;

    final callButton = SizedBox(
      height: 64,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: semantic.duty,
          foregroundColor: semantic.onDuty,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        onPressed: () => run(() => launcher.callPhone(pharmacy.phone)),
        icon: const Icon(Icons.call_rounded, size: 28),
        label: Text(l10n.emergencyCall),
      ),
    );
    final directionsButton = SizedBox(
      height: 64,
      child: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        onPressed: () => run(
          () => launcher.openDirections(
            latitude: pharmacy.location.latitude,
            longitude: pharmacy.location.longitude,
            label: pharmacy.name,
            address: pharmacy.address,
          ),
        ),
        icon: const Icon(Icons.directions_rounded, size: 28),
        label: Text(l10n.emergencyDirections),
      ),
    );

    return Semantics(
      label: [
        pharmacy.name,
        ?distanceText,
        formatPhoneNumber(pharmacy.phone),
      ].join(', '),
      container: true,
      child: Card(
        color: const Color(0xFF2B1115),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pharmacy.name,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DutyBadge(pharmacy: pharmacy, now: now, large: true),
                  if (distanceText != null)
                    Text(
                      distanceText,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: semantic.duty,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formatPhoneNumber(pharmacy.phone),
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              if (useColumnActions)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    callButton,
                    const SizedBox(height: 12),
                    directionsButton,
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: callButton),
                    const SizedBox(width: 12),
                    Expanded(child: directionsButton),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
