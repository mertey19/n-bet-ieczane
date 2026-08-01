import '../../domain/entities/duty_pharmacies_result.dart';
import '../../domain/repositories/pharmacy_repository.dart';
import '../datasources/cached_pharmacy_duty_data_source.dart';
import '../models/pharmacy_mapper.dart';

/// [PharmacyRepository] uygulaması: önbellekli kaynaktan okur, veri
/// modellerini domain varlıklarına çevirir.
class PharmacyRepositoryImpl implements PharmacyRepository {
  PharmacyRepositoryImpl({required this._dataSource, required this._isDemo});

  final CachedPharmacyDutyDataSource _dataSource;
  final bool _isDemo;

  @override
  Future<DutyPharmaciesResult> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
    bool forceRefresh = false,
  }) async {
    final result = await _dataSource.fetch(
      city: city,
      district: district,
      date: date,
      forceRefresh: forceRefresh,
    );
    return DutyPharmaciesResult(
      pharmacies: [for (final model in result.models) model.toEntity()],
      fetchedAt: result.fetchedAt,
      fromCache: result.fromCache,
      isStale: result.isStale,
      isDemo: _isDemo,
    );
  }
}
