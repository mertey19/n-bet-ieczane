import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/pharmacy_duty_model.dart';
import 'pharmacy_duty_data_source.dart';

/// Özel bir REST API'den okuyan kaynak.
///
/// Beklenen uç nokta: `GET {base}/duty-pharmacies?city=&district=&date=`.
/// Yanıt ya doğrudan bir dizi ya da `{"items": [...]}` olabilir. İleride
/// resmi/izinli bir API sağlandığında yalnızca bu sınıf ve `.env` güncellenir.
class RemotePharmacyDutyDataSource implements PharmacyDutyDataSource {
  RemotePharmacyDutyDataSource(this._dio);

  final Dio _dio;

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    try {
      final response = await _dio.get<Object>(
        '/duty-pharmacies',
        queryParameters: {
          'city': city,
          'district': ?district,
          if (date != null) 'date': date.toIso8601String().substring(0, 10),
        },
      );
      final body = response.data;
      final items = switch (body) {
        final List<dynamic> list => list,
        final Map<String, dynamic> map =>
          map['items'] as List<dynamic>? ?? const [],
        _ => const <dynamic>[],
      };
      return [
        for (final item in items)
          PharmacyDutyModel.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    } on DioException catch (error) {
      throw mapDioException(error);
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw UnexpectedException(error.toString());
    }
  }
}
