import '../entities/duty_pharmacies_result.dart';

/// Nöbetçi eczane verisine erişim sözleşmesi.
///
/// Arayüz hiçbir zaman doğrudan API çağırmaz; yalnızca bu sözleşmeyi bilir.
abstract class PharmacyRepository {
  /// Seçili şehir/ilçe için nöbetçi eczaneleri getirir.
  ///
  /// [forceRefresh] true ise önbellek atlanır. Ağ hatasında varsa eski
  /// önbellek verisi, tazelik bilgisiyle birlikte döner.
  Future<DutyPharmaciesResult> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
    bool forceRefresh = false,
  });
}
