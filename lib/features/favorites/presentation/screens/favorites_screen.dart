import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/widgets/brand_app_bar.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../../pharmacies/domain/entities/pharmacy.dart';
import '../../../pharmacies/domain/usecases/pharmacy_list_utils.dart';
import '../../../pharmacies/presentation/widgets/pharmacy_card.dart';
import '../providers/favorites_providers.dart';

/// Favori eczaneler; çevrimdışıyken de görüntülenebilir.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(favoritesProvider);
    final location = ref.watch(
      locationControllerProvider.select((state) => state.location),
    );
    final query = toLowerCaseTr(_searchController.text.trim());

    final sortedItems = sortPharmacies(
      attachDistances(favorites.values.toList(), location),
      PharmacySortMode.distance,
    );
    final items = query.isEmpty
        ? sortedItems
        : sortedItems.where((item) {
            final pharmacy = item.pharmacy;
            final searchable = toLowerCaseTr(
              '${pharmacy.name} ${pharmacy.address} '
              '${pharmacy.district} ${pharmacy.city}',
            );
            return searchable.contains(query);
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const BrandAppBarTitle(),
        actions: const [ThemeModeButton(), SizedBox(width: 8)],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 104),
        children: [
          Text(
            l10n.favoritesTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.favoritesSubtitle,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.favoritesSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 28),
          if (favorites.isEmpty)
            SizedBox(
              height: 380,
              child: EmptyStateView(
                icon: Icons.favorite_border_rounded,
                title: l10n.favoritesEmptyTitle,
                message: l10n.favoritesEmptyBody,
              ),
            )
          else if (items.isEmpty)
            SizedBox(
              height: 340,
              child: EmptyStateView(
                icon: Icons.search_off_rounded,
                title: l10n.emptySearchTitle,
                message: l10n.emptySearchBody,
                actionLabel: l10n.clearFilters,
                onAction: () {
                  _searchController.clear();
                  setState(() {});
                },
              ),
            )
          else ...[
            for (var index = 0; index < items.length; index++) ...[
              _FavoriteCard(item: items[index]),
              if (index != items.length - 1) const SizedBox(height: 14),
            ],
            const SizedBox(height: 24),
            _OfflineTip(
              title: l10n.favoritesTipTitle,
              body: l10n.favoritesTipBody,
            ),
          ],
        ],
      ),
    );
  }
}

class _FavoriteCard extends ConsumerWidget {
  const _FavoriteCard({required this.item});

  final PharmacyWithDistance item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unlisted = ref
        .watch(unlistedFavoriteIdsProvider)
        .contains(item.pharmacy.id);
    if (!unlisted) return PharmacyCard(item: item);

    final semantic = Theme.of(context).semantic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: semantic.warning.withValues(alpha: 0.13),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: semantic.warning,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  l10n.favoriteUnlisted,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: semantic.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        PharmacyCard(item: item),
      ],
    );
  }
}

class _OfflineTip extends StatelessWidget {
  const _OfflineTip({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.offline_pin_outlined,
            color: theme.colorScheme.primary.withValues(alpha: 0.45),
            size: 42,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
