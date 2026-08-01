import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/brand_app_bar.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../providers/pharmacy_providers.dart';
import '../widgets/nearby_header.dart';
import '../widgets/pharmacy_card.dart';
import '../widgets/pharmacy_search_bar.dart';
import '../widgets/sort_bar.dart';

/// Ana ekran: kullanıcıya en yakın nöbetçi eczaneler.
class NearbyScreen extends ConsumerWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listAsync = ref.watch(pharmacyListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const BrandAppBarTitle(),
        actions: const [ThemeModeButton(), SizedBox(width: 8)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'emergency-fab',
        backgroundColor: const Color(0xFF7F111A),
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.emergency),
        icon: const Icon(Icons.dark_mode_rounded),
        label: Text(l10n.emergencyModeButton),
      ),
      body: Column(
        children: [
          const NearbyHeader(),
          Expanded(
            child: listAsync.when(
              loading: () => const SkeletonPharmacyList(),
              error: (error, _) => _ErrorState(error: error),
              data: (items) {
                final totalCount =
                    ref
                        .watch(dutyPharmaciesProvider)
                        .valueOrNull
                        ?.pharmacies
                        .length ??
                    0;
                if (items.isEmpty && totalCount == 0) {
                  return EmptyStateView(
                    icon: Icons.local_pharmacy_outlined,
                    title: l10n.emptyPharmaciesTitle,
                    message: l10n.emptyPharmaciesBody,
                    actionLabel: l10n.changeRegion,
                    onAction: () => context.push(AppRoutes.regionPicker),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(dutyPharmaciesProvider.notifier).refresh(),
                  child: Column(
                    children: [
                      const PharmacySearchBar(),
                      const SortBar(),
                      Expanded(
                        child: items.isEmpty
                            // Bölgede kayıt var ama arama/filtre eşleşmedi.
                            ? EmptyStateView(
                                icon: Icons.search_off_rounded,
                                title: l10n.emptySearchTitle,
                                message: l10n.emptySearchBody,
                                actionLabel: l10n.clearFilters,
                                onAction: () {
                                  ref
                                      .read(
                                        pharmacySearchQueryProvider.notifier,
                                      )
                                      .clear();
                                  ref
                                      .read(pharmacyFiltersProvider.notifier)
                                      .clear();
                                },
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  96,
                                ),
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) =>
                                    PharmacyCard(item: items[index]),
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends ConsumerWidget {
  const _ErrorState({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (error is RegionNotSelectedException) {
      return EmptyStateView(
        icon: Icons.travel_explore_rounded,
        title: l10n.noRegionTitle,
        message: l10n.noRegionBody,
        actionLabel: l10n.selectRegionCta,
        onAction: () => context.push(AppRoutes.regionPicker),
      );
    }
    final isPermissionIssue =
        error is LocationPermissionDeniedException ||
        error is LocationServiceDisabledException;
    return AppErrorView(
      error: error,
      onRetry: () => ref.read(dutyPharmaciesProvider.notifier).refresh(),
      actionLabel: isPermissionIssue ? l10n.changeRegion : null,
      onAction: isPermissionIssue
          ? () => context.push(AppRoutes.regionPicker)
          : null,
    );
  }
}
