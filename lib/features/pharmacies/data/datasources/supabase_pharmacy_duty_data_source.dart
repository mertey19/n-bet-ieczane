import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../models/pharmacy_duty_model.dart';
import 'pharmacy_duty_data_source.dart';

/// Supabase üzerindeki `get_duty_pharmacies` RPC fonksiyonundan okuyan kaynak.
///
/// Fonksiyon tanımı için `supabase/migrations` klasörüne bakın. Veri,
/// yönetici paneli veya izinli kaynaklardan Supabase'e aktarılır; mobil
/// uygulama yalnızca anon anahtar ve RLS ile okur.
class SupabasePharmacyDutyDataSource implements PharmacyDutyDataSource {
  SupabasePharmacyDutyDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    try {
      final result = await _client.rpc(
        'get_duty_pharmacies',
        params: {
          'p_city': city,
          'p_district': district,
          'p_at': (date ?? DateTime.now()).toUtc().toIso8601String(),
        },
      );
      final rows = result as List<dynamic>;
      return [
        for (final row in rows)
          PharmacyDutyModel.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
    } on PostgrestException catch (error) {
      throw ServerException(details: error.message);
    } on AppException {
      rethrow;
    } on Object catch (error) {
      // Supabase istemcisi ağ hatalarını farklı türlerle sarabilir; kalanlar
      // bağlantı problemi olarak ele alınır ve önbelleğe düşülür.
      throw NetworkException(error.toString());
    }
  }
}
