import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../pharmacies/domain/entities/pharmacy.dart';
import '../providers/favorites_providers.dart';

/// Favorilere ekleme/çıkarma butonu; durumu anlık yansıtır ve geri bildirim verir.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isFavorite = ref.watch(
      favoritesProvider.select((map) => map.containsKey(pharmacy.id)),
    );
    final tooltip = isFavorite ? l10n.favoriteRemove : l10n.favoriteAdd;

    return IconButton(
      tooltip: tooltip,
      isSelected: isFavorite,
      selectedIcon: const Icon(Icons.favorite_rounded),
      icon: const Icon(Icons.favorite_border_rounded),
      color: isFavorite ? Theme.of(context).colorScheme.primary : null,
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final added = await ref
            .read(favoritesProvider.notifier)
            .toggle(pharmacy);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                added ? l10n.addedToFavorites : l10n.removedFromFavorites,
              ),
              duration: const Duration(seconds: 2),
            ),
          );
      },
    );
  }
}
