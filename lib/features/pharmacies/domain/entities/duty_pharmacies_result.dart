import 'pharmacy.dart';

/// Nöbetçi eczane sorgusunun sonucu ve veri tazeliği bilgisi.
class DutyPharmaciesResult {
  const DutyPharmaciesResult({
    required this.pharmacies,
    required this.fetchedAt,
    required this.fromCache,
    required this.isStale,
    required this.isDemo,
  });

  final List<Pharmacy> pharmacies;

  /// Verinin kaynaktan alındığı an (önbellekteyse kaydedilme anı).
  final DateTime fetchedAt;

  /// Veri cihaz önbelleğinden mi geldi?
  final bool fromCache;

  /// Önbellek verisi tazelik süresini aştı mı? Kullanıcıya açıkça belirtilir.
  final bool isStale;

  /// Mock kaynaktan gelen demo veri mi? Arayüzde "Demo veri" etiketi gösterilir.
  final bool isDemo;
}
