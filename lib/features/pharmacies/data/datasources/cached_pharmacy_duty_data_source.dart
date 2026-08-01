import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/services/local_cache_service.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../models/pharmacy_duty_model.dart';
import 'pharmacy_duty_data_source.dart';

/// Önbellek üst verisiyle zenginleştirilmiş sorgu sonucu.
class CachedDutyResult {
  const CachedDutyResult({
    required this.models,
    required this.fetchedAt,
    required this.fromCache,
    required this.isStale,
  });

  final List<PharmacyDutyModel> models;
  final DateTime fetchedAt;
  final bool fromCache;
  final bool isStale;
}

/// Herhangi bir [PharmacyDutyDataSource] kaynağını cihaz önbelleğiyle sarar.
///
/// Davranış:
/// * Taze önbellek varsa ağa çıkmadan hemen döner (hızlı açılış).
/// * Önbellek bayat ya da [forceRefresh] ise kaynaktan çeker ve önbelleği yeniler.
/// * Kaynak hatasında elde ne varsa (bayat olsa bile) `fromCache=true` ve
///   `isStale` bilgisiyle döner; hiç veri yoksa hatayı iletir.
class CachedPharmacyDutyDataSource implements PharmacyDutyDataSource {
  CachedPharmacyDutyDataSource({
    required this._inner,
    required this._cache,
    this._ttl = AppConfig.cacheTtl,
    this.cacheNamespace = 'default',
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final PharmacyDutyDataSource _inner;
  final LocalCacheService _cache;
  final Duration _ttl;
  final String cacheNamespace;
  final DateTime Function() _clock;

  String _cacheKey(String city, String? district) =>
      'duty.$cacheNamespace.${toLowerCaseTr(city)}.${district == null ? 'all' : toLowerCaseTr(district)}';

  Future<CachedDutyResult> fetch({
    required String city,
    String? district,
    DateTime? date,
    bool forceRefresh = false,
  }) async {
    final key = _cacheKey(city, district);
    final now = _clock();

    if (!forceRefresh) {
      final entry = _read(key);
      if (entry != null && !entry.isStale(_ttl, now: now)) {
        return CachedDutyResult(
          models: entry.data,
          fetchedAt: entry.savedAt,
          fromCache: true,
          isStale: false,
        );
      }
    }

    try {
      final models = await _inner.getDutyPharmacies(
        city: city,
        district: district,
        date: date,
      );
      await _cache.writeJson(key, [
        for (final model in models) model.toJson(),
      ], now: now);
      return CachedDutyResult(
        models: models,
        fetchedAt: now,
        fromCache: false,
        isStale: false,
      );
    } on AppException {
      final entry = _read(key);
      if (entry != null) {
        return CachedDutyResult(
          models: entry.data,
          fetchedAt: entry.savedAt,
          fromCache: true,
          isStale: entry.isStale(_ttl, now: now),
        );
      }
      rethrow;
    }
  }

  CacheEntry<List<PharmacyDutyModel>>? _read(String key) {
    return _cache.readJson(key, (raw) {
      final list = raw as List<dynamic>;
      return [
        for (final item in list)
          PharmacyDutyModel.fromJson(item as Map<String, dynamic>),
      ];
    });
  }

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    final result = await fetch(city: city, district: district, date: date);
    return result.models;
  }
}
