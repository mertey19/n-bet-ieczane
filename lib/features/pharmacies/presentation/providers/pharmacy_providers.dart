import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/config/env.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/local_cache_service.dart';
import '../../../favorites/presentation/providers/favorites_providers.dart';
import '../../../location/presentation/providers/location_providers.dart';
import '../../data/datasources/cached_pharmacy_duty_data_source.dart';
import '../../data/datasources/izmir_open_api_pharmacy_duty_data_source.dart';
import '../../data/datasources/mock_pharmacy_duty_data_source.dart';
import '../../data/datasources/pharmacy_duty_data_source.dart';
import '../../data/datasources/remote_pharmacy_duty_data_source.dart';
import '../../data/datasources/supabase_pharmacy_duty_data_source.dart';
import '../../data/repositories/pharmacy_repository_impl.dart';
import '../../domain/entities/duty_pharmacies_result.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/repositories/pharmacy_repository.dart';
import '../../domain/usecases/pharmacy_list_utils.dart';

/// Yapılandırmaya göre etkin ham veri kaynağı.
final pharmacyDutyDataSourceProvider = Provider<PharmacyDutyDataSource>((ref) {
  switch (AppConfig.dutyDataSource) {
    case DutyDataSourceKind.mock:
      return MockPharmacyDutyDataSource();
    case DutyDataSourceKind.supabase:
      return SupabasePharmacyDutyDataSource(Supabase.instance.client);
    case DutyDataSourceKind.remote:
      return RemotePharmacyDutyDataSource(
        createDioClient(baseUrl: Env.remoteApiBaseUrl),
      );
    case DutyDataSourceKind.izmirOpenApi:
      return IzmirOpenApiPharmacyDutyDataSource(
        createDioClient(baseUrl: Env.izmirOpenApiUrl),
      );
  }
});

/// Ham kaynağı cihaz önbelleğiyle saran katman.
final cachedPharmacyDutyDataSourceProvider =
    Provider<CachedPharmacyDutyDataSource>((ref) {
      return CachedPharmacyDutyDataSource(
        inner: ref.watch(pharmacyDutyDataSourceProvider),
        cache: ref.watch(localCacheServiceProvider),
        // Kaynak değişince eski kaynağın taze önbelleği yeni kaynakmış gibi
        // gösterilmesin (ör. Supabase -> İzmir Açık Veri geçişi).
        cacheNamespace: AppConfig.dutyDataSource.name,
      );
    });

final pharmacyRepositoryProvider = Provider<PharmacyRepository>((ref) {
  return PharmacyRepositoryImpl(
    dataSource: ref.watch(cachedPharmacyDutyDataSourceProvider),
    isDemo: AppConfig.isDemoData,
  );
});

/// Seçili bölgenin nöbetçi eczaneleri.
///
/// Bölge değiştiğinde otomatik yeniden yüklenir. Bölge seçilmemişse
/// [RegionNotSelectedException] ile hata durumuna geçer; arayüz bunu
/// bölge seçim çağrısına dönüştürür.
class DutyPharmaciesController extends AsyncNotifier<DutyPharmaciesResult> {
  @override
  FutureOr<DutyPharmaciesResult> build() {
    final region = ref.watch(regionControllerProvider);
    if (region == null) throw const RegionNotSelectedException();
    return ref
        .watch(pharmacyRepositoryProvider)
        .getDutyPharmacies(city: region.city, district: region.district);
  }

  /// Kullanıcının başlattığı yenileme; önbelleği atlar.
  Future<void> refresh() async {
    final region = ref.read(regionControllerProvider);
    if (region == null) {
      state = AsyncError(
        const RegionNotSelectedException(),
        StackTrace.current,
      );
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(pharmacyRepositoryProvider)
          .getDutyPharmacies(
            city: region.city,
            district: region.district,
            forceRefresh: true,
          ),
    );
  }
}

final dutyPharmaciesProvider =
    AsyncNotifierProvider<DutyPharmaciesController, DutyPharmaciesResult>(
      DutyPharmaciesController.new,
    );

class SortModeController extends Notifier<PharmacySortMode> {
  @override
  PharmacySortMode build() => PharmacySortMode.distance;

  void select(PharmacySortMode mode) => state = mode;
}

final pharmacySortModeProvider =
    NotifierProvider<SortModeController, PharmacySortMode>(
      SortModeController.new,
    );

/// Serbest metin arama sorgusu (debounce arama çubuğunda uygulanır).
/// Provider global olduğu için sekme geçişlerinde sıfırlanmaz.
class SearchQueryController extends Notifier<String> {
  @override
  String build() => '';

  void set(String query) => state = query.trim();

  void clear() => state = '';
}

final pharmacySearchQueryProvider =
    NotifierProvider<SearchQueryController, String>(SearchQueryController.new);

/// Doğrulanmış / güncel / favoriler filtreleri.
class PharmacyFiltersController extends Notifier<PharmacyListFilters> {
  @override
  PharmacyListFilters build() => const PharmacyListFilters();

  void toggleVerified() =>
      state = state.copyWith(onlyVerified: !state.onlyVerified);

  void toggleFresh() => state = state.copyWith(onlyFresh: !state.onlyFresh);

  void toggleFavorites() =>
      state = state.copyWith(onlyFavorites: !state.onlyFavorites);

  void clear() => state = const PharmacyListFilters();
}

final pharmacyFiltersProvider =
    NotifierProvider<PharmacyFiltersController, PharmacyListFilters>(
      PharmacyFiltersController.new,
    );

/// Mesafeleri hesaplanmış, arama + filtreler uygulanmış ve seçili ölçüte
/// göre sıralanmış liste.
final pharmacyListProvider = Provider<AsyncValue<List<PharmacyWithDistance>>>((
  ref,
) {
  final asyncResult = ref.watch(dutyPharmaciesProvider);
  final location = ref.watch(
    locationControllerProvider.select((state) => state.location),
  );
  final sortMode = ref.watch(pharmacySortModeProvider);
  final query = ref.watch(pharmacySearchQueryProvider);
  final filters = ref.watch(pharmacyFiltersProvider);
  final favoriteIds = filters.onlyFavorites
      ? ref.watch(favoritesProvider.select((map) => map.keys.toSet()))
      : const <String>{};

  return asyncResult.whenData((result) {
    var items = attachDistances(result.pharmacies, location);
    items = filterPharmacies(items, query: query.isEmpty ? null : query);
    items = applyListFilters(
      items,
      filters,
      favoriteIds: favoriteIds,
      now: DateTime.now(),
      verificationMaxAge: AppConfig.recordVerificationMaxAge,
    );
    return sortPharmacies(items, sortMode);
  });
});

/// Gece Acil Modu: sıralama tercihi ne olursa olsun en yakın N eczane.
final emergencyPharmaciesProvider =
    Provider<AsyncValue<List<PharmacyWithDistance>>>((ref) {
      final asyncResult = ref.watch(dutyPharmaciesProvider);
      final location = ref.watch(
        locationControllerProvider.select((state) => state.location),
      );
      return asyncResult.whenData((result) {
        final sorted = sortPharmacies(
          attachDistances(result.pharmacies, location),
          PharmacySortMode.distance,
        );
        return sorted.take(AppConfig.emergencyPharmacyCount).toList();
      });
    });

/// Haritada seçili eczane kimliği.
class SelectedPharmacyController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? pharmacyId) => state = pharmacyId;
}

final selectedPharmacyIdProvider =
    NotifierProvider<SelectedPharmacyController, String?>(
      SelectedPharmacyController.new,
    );

/// Kimliğe göre eczane; önce güncel listede, yoksa favorilerde aranır.
/// Böylece detay ekranı çevrimdışıyken favoriler için de çalışır.
final pharmacyByIdProvider = Provider.family<Pharmacy?, String>((ref, id) {
  final pharmacies = ref.watch(dutyPharmaciesProvider).valueOrNull?.pharmacies;
  if (pharmacies != null) {
    for (final pharmacy in pharmacies) {
      if (pharmacy.id == id) return pharmacy;
    }
  }
  return ref.watch(favoritesProvider)[id];
});

/// Kimliğe göre mesafe bilgili eczane (detay ekranı için).
final pharmacyWithDistanceByIdProvider =
    Provider.family<PharmacyWithDistance?, String>((ref, id) {
      final pharmacy = ref.watch(pharmacyByIdProvider(id));
      if (pharmacy == null) return null;
      final location = ref.watch(
        locationControllerProvider.select((state) => state.location),
      );
      return attachDistances([pharmacy], location).first;
    });
