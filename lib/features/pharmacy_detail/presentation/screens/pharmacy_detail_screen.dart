import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/errors/error_localizer.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/services/launcher_service.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../core/utils/duty_time_utils.dart';
import '../../../../core/utils/geo_utils.dart';
import '../../../../core/utils/phone_utils.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/freshness_label.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../../pharmacies/domain/entities/pharmacy.dart';
import '../../../pharmacies/presentation/providers/pharmacy_providers.dart';
import '../../../pharmacies/presentation/widgets/data_notice.dart';
import '../../../pharmacies/presentation/widgets/duty_badge.dart';
import '../../../pharmacies/presentation/widgets/pharmacy_map_view.dart';

/// Eczane detay ekranı: tüm bilgiler ve aksiyonlar.
class PharmacyDetailScreen extends ConsumerWidget {
  const PharmacyDetailScreen({super.key, required this.pharmacyId});

  final String pharmacyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final item = ref.watch(pharmacyWithDistanceByIdProvider(pharmacyId));

    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateView(
          icon: Icons.search_off_rounded,
          title: l10n.detailNotFound,
          actionLabel: l10n.close,
          onAction: () => context.pop(),
        ),
      );
    }
    return _PharmacyDetailBody(item: item);
  }
}

class _PharmacyDetailBody extends ConsumerWidget {
  const _PharmacyDetailBody({required this.item});

  final PharmacyWithDistance item;

  /// Paylaşım metni: ad, adres, telefon, nöbet, harita bağlantısı ve veri
  /// güncelleme zamanı. Demo veri paylaşılırken açıkça belirtilir.
  String _buildShareText(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pharmacy = item.pharmacy;
    final result = ref.read(dutyPharmaciesProvider).valueOrNull;

    final mapUrl =
        isValidCoordinate(
          pharmacy.location.latitude,
          pharmacy.location.longitude,
        )
        ? 'https://www.google.com/maps/search/?api=1&query='
              '${pharmacy.location.latitude},${pharmacy.location.longitude}'
        : 'https://www.google.com/maps/search/?api=1&query='
              '${Uri.encodeComponent(pharmacy.address)}';

    final lines = [
      pharmacy.name,
      pharmacy.address,
      '${l10n.sharePhoneLabel}: ${formatPhoneNumber(pharmacy.phone)}',
      '${l10n.shareDutyLabel}: '
          '${formatDutyWindow(pharmacy.duty.start, pharmacy.duty.end, locale: l10n.localeName)}',
      '${l10n.shareMapLabel}: $mapUrl',
      if (result != null)
        '${l10n.shareUpdatedLabel}: '
            '${DateFormat.yMd(l10n.localeName).add_Hm().format(result.fetchedAt)}',
      if (pharmacy.source == 'mock') '',
      if (pharmacy.source == 'mock') l10n.shareDemoNotice,
    ];
    return lines.join('\n');
  }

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

    return Scaffold(
      appBar: AppBar(
        title: Text(pharmacy.name),
        actions: [FavoriteButton(pharmacy: pharmacy)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          _DetailHero(pharmacy: pharmacy),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (pharmacy.source == 'mock')
                Chip(
                  avatar: Icon(
                    Icons.science_outlined,
                    size: 16,
                    color: theme.colorScheme.tertiary,
                  ),
                  label: Text(l10n.demoDataBadge),
                  visualDensity: VisualDensity.compact,
                ),
              if (pharmacy.isVerified)
                Chip(
                  avatar: Icon(
                    Icons.verified_rounded,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  label: Text(l10n.verifiedBadge),
                  visualDensity: VisualDensity.compact,
                ),
              if (item.distanceMeters != null)
                Chip(
                  avatar: const Icon(Icons.near_me_rounded, size: 16),
                  label: Text(
                    l10n.distanceApprox(
                      formatDistance(
                        item.distanceMeters!,
                        locale: l10n.localeName,
                      ),
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              if (item.travelDuration != null)
                Chip(
                  avatar: const Icon(Icons.directions_car_rounded, size: 16),
                  label: Text(
                    l10n.travelDurationMinutes(item.travelDuration!.inMinutes),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 16),
          // Ana aksiyonlar tasarım gereği en üstte: dolgulu kırmızı yol
          // tarifi + nötr gri arama (stitch detay ekranı).
          Row(
            children: [
              Expanded(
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
                  icon: const Icon(Icons.directions_rounded),
                  label: Text(l10n.directions),
                ),
              ),
              const SizedBox(width: 12),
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
                  icon: const Icon(Icons.call_rounded),
                  label: Text(l10n.call),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            icon: Icons.schedule_rounded,
            title: l10n.dutyHoursLabel,
            child: Text(
              formatDutyWindow(
                pharmacy.duty.start,
                pharmacy.duty.end,
                locale: l10n.localeName,
              ),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.phone_outlined,
            title: l10n.contactSectionTitle,
            onTap: () =>
                _run(context, () => launcher.callPhone(pharmacy.phone)),
            child: Text(
              formatPhoneNumber(pharmacy.phone),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.map_outlined,
            title: l10n.addressSectionTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pharmacy.address,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 4),
                Text(
                  '${pharmacy.district} / ${pharmacy.city}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                _MapPreview(pharmacy: pharmacy),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            icon: Icons.cloud_outlined,
            title: l10n.dataSourceLabel,
            child: Text(
              pharmacy.lastVerifiedAt == null
                  ? sourceDisplayName(l10n, pharmacy.source)
                  : '${sourceDisplayName(l10n, pharmacy.source)} • '
                        '${l10n.verifiedRelative(relativeAgeText(l10n, DateTime.now().difference(pharmacy.lastVerifiedAt!)))}',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                      ClipboardData(
                        text:
                            '${pharmacy.name}\n${pharmacy.address}\n${formatPhoneNumber(pharmacy.phone)}',
                      ),
                    );
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text(l10n.addressCopied)),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: Text(l10n.copyAddress),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _run(context, () async {
                    await SharePlus.instance.share(
                      ShareParams(text: _buildShareText(context, ref)),
                    );
                  }),
                  icon: const Icon(Icons.share_rounded),
                  label: Text(l10n.share),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push(AppRoutes.report(pharmacy.id)),
            icon: const Icon(Icons.flag_outlined),
            label: Text(l10n.reportIssue),
          ),
          const SizedBox(height: 16),
          // Kullanıcı güvenliği notu: her zaman görünür, korkutmayan dil.
          Semantics(
            container: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.safetyCallVerify,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Clinical Precision bölüm kartı: açık mavi-gri zemin, kırmızı ikon +
/// bölüm başlığı, altında içerik (stitch detay ekranı düzeni).
class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: SizedBox(
        height: 220,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (pharmacy.photoUrl != null)
              CachedNetworkImage(
                imageUrl: pharmacy.photoUrl!,
                fit: BoxFit.cover,
                placeholder: (_, _) => const _DetailHeroFallback(),
                errorWidget: (_, _, _) => const _DetailHeroFallback(),
              )
            else
              const _DetailHeroFallback(),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x99000000)],
                  stops: [0.48, 1],
                ),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: DutyBadge(pharmacy: pharmacy, large: true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailHeroFallback extends StatelessWidget {
  const _DetailHeroFallback();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.92),
            const Color(0xFF7F111A),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.local_pharmacy_outlined,
          size: 86,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Dokunulduğunda harita sekmesine götüren küçük harita önizlemesi.
class _MapPreview extends ConsumerWidget {
  const _MapPreview({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 160,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: PharmacyMapView(
                initialLatitude: pharmacy.location.latitude,
                initialLongitude: pharmacy.location.longitude,
                initialZoom: 15,
                markers: [
                  MapMarkerData(
                    id: pharmacy.id,
                    latitude: pharmacy.location.latitude,
                    longitude: pharmacy.location.longitude,
                    selected: true,
                  ),
                ],
                onMarkerTap: (_) {},
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  ref
                      .read(selectedPharmacyIdProvider.notifier)
                      .select(pharmacy.id);
                  context.go(AppRoutes.map);
                },
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Chip(
                      avatar: const Icon(Icons.map_outlined, size: 16),
                      label: Text(l10n.showOnMap),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
