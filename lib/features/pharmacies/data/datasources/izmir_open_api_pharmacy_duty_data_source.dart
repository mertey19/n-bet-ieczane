import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/utils/geo_utils.dart';
import '../../../../core/utils/turkish_strings.dart';
import '../models/pharmacy_duty_model.dart';
import 'pharmacy_duty_data_source.dart';

/// İzmir Büyükşehir Belediyesi Açık Veri API'sinden güncel nöbet listesini
/// okur.
///
/// Endpoint parametre almaz ve yalnızca İzmir'i kapsar. API'deki [Bolge]
/// alanı idarî ilçeden farklı bir eczane nöbet bölgesidir (ör. `BORNOVA 1`).
/// Bu nedenle ilçe filtresi aşağıdaki açık eşleme üzerinden uygulanırken
/// modelde belediyenin özgün bölge adı korunur.
class IzmirOpenApiPharmacyDutyDataSource implements PharmacyDutyDataSource {
  IzmirOpenApiPharmacyDutyDataSource(this._dio, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const String sourceCode = 'izmir_open_api';
  static const String coverageCity = 'İzmir';

  final Dio _dio;
  final DateTime Function() _clock;

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    // Endpoint yalnızca İzmir verisi sağlar. Başka bir şehre İzmir kaydı
    // sızdırmak yerine ağa çıkmadan boş sonuç döndürülür.
    if (!_sameText(city, coverageCity)) return const [];

    try {
      final response = await _dio.get<Object>('');
      final body = response.data;
      if (body is! List<dynamic>) {
        throw ServerException(
          statusCode: response.statusCode,
          details: 'İzmir OpenAPI yanıtı JSON dizisi değil.',
        );
      }

      final fetchedAt = _clock().toUtc();
      final parsed = <PharmacyDutyModel>[];
      for (final item in body) {
        if (item is! Map) continue;
        final model = _mapRecord(
          Map<String, dynamic>.from(item),
          fetchedAt: fetchedAt,
        );
        if (model != null) parsed.add(model);
      }

      // Dolu bir yanıtın hiçbir satırı okunamıyorsa bunu "sonuç yok" diye
      // gizleme; şema değişikliği olarak açık sunucu hatasına dönüştür.
      if (body.isNotEmpty && parsed.isEmpty) {
        throw ServerException(
          statusCode: response.statusCode,
          details: 'İzmir OpenAPI kayıtları beklenen şemayla eşleşmedi.',
        );
      }

      return [
        for (final model in parsed)
          if (_matchesRequestedDate(model.dutyStart, date) &&
              _matchesDistrict(model.district, district))
            model,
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

PharmacyDutyModel? _mapRecord(
  Map<String, dynamic> record, {
  required DateTime fetchedAt,
}) {
  final name = _text(record['Adi']);
  final phone = _text(record['Telefon']);
  final address = _text(record['Adres']);
  final region = _text(record['Bolge']);
  final serviceStart = _parseIzmirTimestamp(_text(record['Tarih']));
  final coordinates = _parseCoordinates(
    record['LokasyonX'],
    record['LokasyonY'],
  );

  if (name.isEmpty ||
      phone.isEmpty ||
      address.isEmpty ||
      region.isEmpty ||
      serviceStart == null ||
      coordinates == null) {
    return null;
  }

  // API ayrı başlangıç/bitiş saatleri sunmuyor. `Tarih` alanı listenin
  // belediye sistemindeki günlük hizmet penceresinin başlangıcıdır; kayıtlar
  // bir sonraki günlük yenilemeye kadar geçerli kabul edilir. Kullanıcıya
  // ayrıca yola çıkmadan önce telefonla doğrulama uyarısı gösterilir.
  final dutyEnd = serviceStart.add(const Duration(hours: 24));
  return PharmacyDutyModel(
    id: _stableId(name: name, phone: phone),
    name: name,
    phone: phone,
    address: address,
    city: IzmirOpenApiPharmacyDutyDataSource.coverageCity,
    district: region,
    latitude: coordinates.$1,
    longitude: coordinates.$2,
    source: IzmirOpenApiPharmacyDutyDataSource.sourceCode,
    isVerified: true,
    dutyStart: serviceStart,
    dutyEnd: dutyEnd,
    lastVerifiedAt: fetchedAt,
  );
}

String _text(Object? value) => value?.toString().trim() ?? '';

double? _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(_text(value).replaceAll(',', '.'));
}

/// Canlı serviste `LokasyonX=38.x`, `LokasyonY=27.x` olduğundan X enlem,
/// Y boylamdır. Resmî PDF'deki eksen açıklaması ters yazıldığı için olası bir
/// servis düzeltmesine karşı iki yön de coğrafi geçerlilik ile denenir.
(double, double)? _parseCoordinates(Object? rawX, Object? rawY) {
  final x = _number(rawX);
  final y = _number(rawY);
  if (x == null || y == null) return null;

  if (_isInIzmirEnvelope(latitude: x, longitude: y)) return (x, y);
  if (_isInIzmirEnvelope(latitude: y, longitude: x)) return (y, x);
  return null;
}

bool _isInIzmirEnvelope({required double latitude, required double longitude}) {
  return isValidCoordinate(latitude, longitude) &&
      latitude >= 37.7 &&
      latitude <= 39.6 &&
      longitude >= 25.8 &&
      longitude <= 28.6;
}

/// API saat dilimi eki taşımayan İzmir yerel saati döndürür. Türkiye yıl boyu
/// UTC+3 kullandığı için an, cihaz saat diliminden bağımsız olarak UTC'ye
/// çevrilir.
DateTime? _parseIzmirTimestamp(String raw) {
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})',
  ).firstMatch(raw);
  if (match == null) return null;

  int part(int index) => int.parse(match.group(index)!);
  try {
    return DateTime.utc(
      part(1),
      part(2),
      part(3),
      part(4) - 3,
      part(5),
      part(6),
    );
  } on Object {
    return null;
  }
}

String _stableId({required String name, required String phone}) {
  // Günlük listede EczaneId çoğunlukla -1 geliyor. Adres yazımı değişse bile
  // favori kimliği korunabilsin diye resmî ad + telefon bileşimi kullanılır.
  final identity = '${toLowerCaseTr(name)}|$phone';
  final encoded = base64Url.encode(utf8.encode(identity)).replaceAll('=', '');
  return 'izmir-$encoded';
}

bool _matchesRequestedDate(DateTime dutyStartUtc, DateTime? requestedDate) {
  if (requestedDate == null) return true;
  final serviceDate = dutyStartUtc.add(const Duration(hours: 3));
  return serviceDate.year == requestedDate.year &&
      serviceDate.month == requestedDate.month &&
      serviceDate.day == requestedDate.day;
}

bool _sameText(String left, String right) =>
    _normalize(left) == _normalize(right);

String _normalize(String input) =>
    toLowerCaseTr(input).trim().replaceAll(RegExp(r'\s+'), ' ');

bool _matchesDistrict(String dutyRegion, String? requestedDistrict) {
  if (requestedDistrict == null || requestedDistrict.trim().isEmpty) {
    return true;
  }

  final district = _normalize(requestedDistrict);
  final region = _normalize(dutyRegion);
  if (district == region) return true;
  return _districtRegions[district]?.contains(region) ?? false;
}

/// İzmir Eczacı Odası/Belediye nöbet bölgelerinin idarî ilçelere eşlemesi.
/// API'nin `IlceId` alanı hâlen tüm satırlarda 0 döndüğü için bu tablo
/// gereklidir. Yeni/bilinmeyen bölgeler "tüm ilçeler" görünümünde kaybolmaz;
/// yalnızca yanlış bir ilçeye atanmaz.
final Map<String, Set<String>> _districtRegions = {
  'aliağa': {'aliağa', 'yeni şakran'},
  'balçova': {'balçova', 'balçova-2', 'inciraltı'},
  'bayındır': {'bayındır'},
  'bayraklı': {'bayraklı', 'gümüşpala'},
  'bergama': {'bergama'},
  'beydağ': {'beydağ'},
  'bornova': {
    'altındağ',
    'atatürk',
    'bornova 1',
    'bornova 2',
    'bornova 3',
    'bornova 4',
    'çam dibi',
    'çamdibi',
    'pınarbaşı',
  },
  'buca': {'buca 1', 'buca 2', 'evka 1', 'gediz', 'şirinyer'},
  'çeşme': {'çeşme'},
  'çiğli': {'çiğli'},
  'dikili': {'dikili', 'çandarlı'},
  'foça': {'eski foça', 'yeni foça'},
  'gaziemir': {'gaziemir', 'sarnıç'},
  'güzelbahçe': {'güzelbahçe'},
  'karabağlar': {
    'basın sitesi',
    'bozyaka',
    'eskiizmir-cennetçeşme',
    'karabağlar',
    'yeşilyurt',
  },
  'karaburun': {'karaburun', 'mordoğan'},
  'karşıyaka': {'karşıyaka 1', 'karşıyaka 2', 'karşıyaka 3', 'karşıyaka 4'},
  'kemalpaşa': {'kemalpaşa'},
  'kınık': {'kınık'},
  'kiraz': {'kiraz'},
  'konak': {
    'alsancak',
    'alsancak-basmane',
    'eşrefpaşa',
    'gültepe',
    'hatay',
    'mithatpaşa',
    'üçyol',
    'yenişehir',
  },
  'menderes': {'menderes', 'özdere', 'gümüldür-özdere', 'gümüldür-ürkmez'},
  'menemen': {'menemen', 'menemen 2'},
  'narlıdere': {'narlıdere'},
  'ödemiş': {'ödemiş'},
  'seferihisar': {'seferihisar', 'seferihisar-sığacık bölgesi', 'sığacık'},
  'selçuk': {'selçuk'},
  'tire': {'tire'},
  'torbalı': {'torbalı', 'ayrancılar'},
  'urla': {'çeşmealtı-iskele', 'urla', 'zeytinalanı'},
};
