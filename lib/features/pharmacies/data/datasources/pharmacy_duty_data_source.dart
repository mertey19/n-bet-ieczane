import '../models/pharmacy_duty_model.dart';

/// Nöbetçi eczane verisi sağlayıcılarının ortak sözleşmesi.
///
/// Uygulama; resmi/izinli API, eczacı odası kaynağı, belediye verisi veya
/// yönetici panelinden beslenen Supabase gibi farklı kaynaklarla çalışabilir.
/// Kaynak değişimi yalnızca yeni bir implementasyon eklemekten ibarettir;
/// arayüz kodu etkilenmez. İzinsiz web scraping yapılmaz.
abstract class PharmacyDutyDataSource {
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  });
}
