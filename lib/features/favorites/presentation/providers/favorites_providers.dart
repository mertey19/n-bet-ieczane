import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/preferences.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../../pharmacies/domain/entities/pharmacy.dart';
import '../../../pharmacies/presentation/providers/pharmacy_providers.dart';
import '../../data/favorites_local_data_source.dart';
import '../../data/favorites_repository_impl.dart';
import '../../domain/favorites_repository.dart';

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepositoryImpl(
    local: FavoritesLocalDataSource(ref.watch(sharedPreferencesProvider)),
    remote: AppConfig.supabaseConfigured ? Supabase.instance.client : null,
  );
});

/// Favori eczaneler; anahtar eczane kimliğidir.
class FavoritesController extends Notifier<Map<String, Pharmacy>> {
  @override
  Map<String, Pharmacy> build() {
    final repository = ref.watch(favoritesRepositoryProvider);
    return {for (final pharmacy in repository.getAll()) pharmacy.id: pharmacy};
  }

  bool isFavorite(String pharmacyId) => state.containsKey(pharmacyId);

  /// Favori durumunu değiştirir; yeni durumu (favori mi?) döndürür.
  Future<bool> toggle(Pharmacy pharmacy) async {
    final repository = ref.read(favoritesRepositoryProvider);
    if (isFavorite(pharmacy.id)) {
      state = {...state}..remove(pharmacy.id);
      await repository.remove(pharmacy.id);
      return false;
    }
    state = {...state, pharmacy.id: pharmacy};
    await repository.save(pharmacy);
    return true;
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesController, Map<String, Pharmacy>>(
      FavoritesController.new,
    );

/// Güncel bölge listesinde artık yer almayan favori kimlikleri.
///
/// Yalnızca taze (önbellekten gelmeyen) sonuçla ve bölge geneli (ilçe
/// filtresi olmadan) yüklendiğinde değerlendirilir; aksi halde "artık
/// listelenmiyor" iddiası güvenilir olmaz ve boş küme döner.
final unlistedFavoriteIdsProvider = Provider<Set<String>>((ref) {
  final favorites = ref.watch(favoritesProvider);
  if (favorites.isEmpty) return const {};
  final region = ref.watch(regionControllerProvider);
  final result = ref.watch(dutyPharmaciesProvider).valueOrNull;
  if (region == null ||
      region.district != null ||
      result == null ||
      result.fromCache ||
      result.pharmacies.isEmpty) {
    return const {};
  }
  final listedIds = {for (final pharmacy in result.pharmacies) pharmacy.id};
  return {
    for (final favorite in favorites.values)
      if (toLowerCaseTr(favorite.city) == toLowerCaseTr(region.city) &&
          !listedIds.contains(favorite.id))
        favorite.id,
  };
});
