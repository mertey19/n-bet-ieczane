import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/usecases/pharmacy_list_utils.dart';
import '../providers/pharmacy_providers.dart';

/// Liste sıralama ve filtre çubuğu.
///
/// Sıralama tekli seçim (ChoiceChip), filtreler çoklu seçimdir (FilterChip).
/// State global provider'larda tutulur; sekme geçişlerinde sıfırlanmaz.
class SortBar extends ConsumerWidget {
  const SortBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(pharmacySortModeProvider);
    final filters = ref.watch(pharmacyFiltersProvider);
    final filtersNotifier = ref.read(pharmacyFiltersProvider.notifier);

    String sortLabel(PharmacySortMode mode) => switch (mode) {
      PharmacySortMode.distance => l10n.sortByDistance,
      PharmacySortMode.name => l10n.sortByName,
      PharmacySortMode.dutyEnd => l10n.sortByDutyEnd,
    };

    final chips = <Widget>[
      for (final mode in PharmacySortMode.values)
        ChoiceChip(
          label: Text(sortLabel(mode)),
          selected: selected == mode,
          onSelected: (_) =>
              ref.read(pharmacySortModeProvider.notifier).select(mode),
        ),
      const SizedBox(height: 32, child: VerticalDivider(width: 16)),
      FilterChip(
        avatar: filters.onlyVerified
            ? null
            : const Icon(Icons.verified_outlined, size: 16),
        label: Text(l10n.filterVerified),
        selected: filters.onlyVerified,
        onSelected: (_) => filtersNotifier.toggleVerified(),
      ),
      FilterChip(
        avatar: filters.onlyFresh
            ? null
            : const Icon(Icons.update_rounded, size: 16),
        label: Text(l10n.filterFreshRecords),
        selected: filters.onlyFresh,
        onSelected: (_) => filtersNotifier.toggleFresh(),
      ),
      FilterChip(
        avatar: filters.onlyFavorites
            ? null
            : const Icon(Icons.favorite_border_rounded, size: 16),
        label: Text(l10n.filterFavorites),
        selected: filters.onlyFavorites,
        onSelected: (_) => filtersNotifier.toggleFavorites(),
      ),
    ];

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) => chips[index],
      ),
    );
  }
}
