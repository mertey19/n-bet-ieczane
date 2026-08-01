import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/brand_app_bar.dart';
import '../../../../core/errors/error_localizer.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/services/launcher_service.dart';
import '../../../../core/utils/distance_utils.dart';
import '../../../../core/utils/geo_utils.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/data/turkey_provinces.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../domain/entities/pharmacy.dart';
import '../providers/pharmacy_providers.dart';
import '../widgets/data_notice.dart';
import '../widgets/duty_badge.dart';
import '../widgets/pharmacy_map_view.dart';

/// Ankara merkezi: hiçbir konum/bölge bilgisi yokken harita başlangıcı.
const (double, double) _fallbackCenter = (39.9334, 32.8597);

/// Nöbetçi eczaneleri harita üzerinde gösteren ekran.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  AppMapController? _mapController;
  double _zoom = 13;

  (double, double) _initialCenter() {
    final selectedId = ref.read(selectedPharmacyIdProvider);
    if (selectedId != null) {
      final selected = ref.read(pharmacyByIdProvider(selectedId));
      if (selected != null) {
        return (selected.location.latitude, selected.location.longitude);
      }
    }
    final location = ref.read(locationControllerProvider).location;
    if (location != null) return (location.latitude, location.longitude);
    final region = ref.read(regionControllerProvider);
    if (region != null) {
      final province = provinceByName(region.city);
      if (province != null) return (province.latitude, province.longitude);
    }
    return _fallbackCenter;
  }

  Future<void> _goToMyLocation() async {
    await ref.read(locationControllerProvider.notifier).refresh();
    final location = ref.read(locationControllerProvider).location;
    if (location != null) {
      _mapController?.move(location.latitude, location.longitude, zoom: 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final itemsAsync = ref.watch(pharmacyListProvider);
    final selectedId = ref.watch(selectedPharmacyIdProvider);
    final location = ref.watch(
      locationControllerProvider.select((state) => state.location),
    );

    final items = itemsAsync.valueOrNull ?? const <PharmacyWithDistance>[];
    final selectedItem = selectedId == null
        ? null
        : items
              .where((item) => item.pharmacy.id == selectedId)
              .cast<PharmacyWithDistance?>()
              .firstWhere((_) => true, orElse: () => null);

    final error = itemsAsync.hasError && items.isEmpty
        ? itemsAsync.error
        : null;
    final center = _initialCenter();

    return Scaffold(
      appBar: AppBar(
        title: const BrandAppBarTitle(),
        actions: const [ThemeModeButton(), SizedBox(width: 8)],
      ),
      body: error != null
          ? AppErrorView(
              error: error,
              onRetry: () =>
                  ref.read(dutyPharmaciesProvider.notifier).refresh(),
            )
          : Stack(
              children: [
                PharmacyMapView(
                  initialLatitude: center.$1,
                  initialLongitude: center.$2,
                  initialZoom: _zoom,
                  markers: [
                    // Geçersiz koordinatlı kayıtlar haritada gösterilmez;
                    // listede yer almaya devam ederler.
                    for (final item in items)
                      if (isValidCoordinate(
                        item.pharmacy.location.latitude,
                        item.pharmacy.location.longitude,
                      ))
                        MapMarkerData(
                          id: item.pharmacy.id,
                          latitude: item.pharmacy.location.latitude,
                          longitude: item.pharmacy.location.longitude,
                          selected: item.pharmacy.id == selectedId,
                        ),
                  ],
                  userLatitude: location?.latitude,
                  userLongitude: location?.longitude,
                  onMarkerTap: (id) =>
                      ref.read(selectedPharmacyIdProvider.notifier).select(id),
                  onMapTap: () => ref
                      .read(selectedPharmacyIdProvider.notifier)
                      .select(null),
                  onControllerReady: (controller) =>
                      _mapController = controller,
                  onZoomChanged: (zoom) => _zoom = zoom,
                ),
                Positioned(
                  left: 16,
                  top: 14,
                  child: Material(
                    color: Theme.of(context).colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    elevation: 3,
                    shadowColor: Colors.black26,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => context.go(AppRoutes.nearby),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.format_list_bulleted_rounded,
                              size: 20,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 9),
                            Text(
                              l10n.mapBackToList,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (itemsAsync.isLoading)
                  const Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    ),
                  ),
                Positioned(
                  right: 16,
                  bottom: selectedItem == null ? 24 : 238,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'map-my-location',
                        tooltip: l10n.mapMyLocation,
                        onPressed: _goToMyLocation,
                        child: const Icon(Icons.my_location_rounded),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'map-zoom-in',
                        tooltip: l10n.mapZoomIn,
                        onPressed: () => _mapController?.zoomBy(1),
                        child: const Icon(Icons.add_rounded),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'map-zoom-out',
                        tooltip: l10n.mapZoomOut,
                        onPressed: () => _mapController?.zoomBy(-1),
                        child: const Icon(Icons.remove_rounded),
                      ),
                    ],
                  ),
                ),
                if (selectedItem != null)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: _SelectedPharmacyPanel(item: selectedItem),
                  ),
              ],
            ),
    );
  }
}

/// Haritada seçilen eczanenin alt bilgi paneli.
class _SelectedPharmacyPanel extends ConsumerWidget {
  const _SelectedPharmacyPanel({required this.item});

  final PharmacyWithDistance item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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

    // Clinical Precision harita alt kartı: geniş yuvarlatılmış beyaz yüzey,
    // yumuşak gölge, nötr gri "Ara" + dolgulu kırmızı "Yol tarifi".
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 10, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pharmacy.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => ref
                        .read(selectedPharmacyIdProvider.notifier)
                        .select(null),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DutyBadge(pharmacy: pharmacy),
                  if (item.distanceMeters != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.directions_walk_rounded,
                          size: 16,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          l10n.distanceApprox(
                            formatDistance(
                              item.distanceMeters!,
                              locale: l10n.localeName,
                            ),
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                pharmacy.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                      ),
                      onPressed: () {
                        showDataNoticeIfNeeded(context, ref);
                        run(() => launcher.callPhone(pharmacy.phone));
                      },
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: Text(l10n.call),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () {
                        showDataNoticeIfNeeded(context, ref);
                        run(
                          () => launcher.openDirections(
                            latitude: pharmacy.location.latitude,
                            longitude: pharmacy.location.longitude,
                            label: pharmacy.name,
                            address: pharmacy.address,
                          ),
                        );
                      },
                      icon: const Icon(Icons.directions_rounded, size: 18),
                      label: Text(l10n.directions),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () =>
                      context.push(AppRoutes.pharmacyDetail(pharmacy.id)),
                  child: Text(l10n.details),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
