import 'duty_pharmacy_import_result.dart';

/// Nöbetçi eczane verisi sağlayan kaynakların ortak sözleşmesi.
///
/// Her adaptör ham kaynağı okur, kayıtları normalize eder ve doğrulama
/// sonuçlarıyla birlikte döndürür. UI bu arayüzü asla doğrudan çağırmaz;
/// içe aktarma [DutyPharmacyImportService] üzerinden yürütülür ve hedefe
/// yazma işlemi ayrı bir sink katmanında yapılır.
///
/// İzinsiz web scraping bu altyapıyla da yapılmaz; adaptörler yalnızca
/// resmi/izinli uç noktalara veya yöneticinin sağladığı dosyalara bağlanır.
abstract interface class DutyPharmacySourceAdapter {
  /// Kaynağı ayırt eden kimlik (`rest`, `json_file`, `csv_file`, `mock` ...).
  String get sourceId;

  Future<DutyPharmacyImportResult> fetch({
    required DateTime date,
    String? city,
    String? district,
  });
}
