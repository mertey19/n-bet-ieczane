import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/network/dio_client.dart';
import 'package:nobetci_eczanem/features/pharmacies/data/datasources/izmir_open_api_pharmacy_duty_data_source.dart';

class _MockDio extends Mock implements Dio {}

Response<Object> _response(Object data) => Response<Object>(
  requestOptions: RequestOptions(path: ''),
  statusCode: 200,
  data: data,
);

Map<String, Object> _record({
  String name = 'ÖRNEK ECZANESİ',
  String region = 'BORNOVA 1',
  Object locationX = '38.429270',
  Object locationY = '27.195993',
  String date = '2026-08-01T08:00:00',
}) => {
  'Tarih': date,
  'LokasyonY': locationY,
  'LokasyonX': locationX,
  'BolgeAciklama': '',
  'Adi': name,
  'Telefon': '02321234567',
  'Adres': 'Kazımdirik Mah. 1 Sok. No:1',
  'BolgeId': 12,
  'Bolge': region,
  'UzaklikMetre': 0,
  'EczaneId': -1,
  'IlceId': 0,
};

void main() {
  late _MockDio dio;
  late IzmirOpenApiPharmacyDutyDataSource source;

  setUp(() {
    dio = _MockDio();
    source = IzmirOpenApiPharmacyDutyDataSource(
      dio,
      clock: () => DateTime.utc(2026, 8, 1, 12),
    );
  });

  test('belediye kaydını uygulama modeline güvenli biçimde eşler', () async {
    when(
      () => dio.get<Object>(''),
    ).thenAnswer((_) async => _response([_record()]));

    final result = await source.getDutyPharmacies(city: 'İzmir');

    expect(result, hasLength(1));
    final model = result.single;
    expect(model.name, 'ÖRNEK ECZANESİ');
    expect(model.city, 'İzmir');
    expect(model.district, 'BORNOVA 1');
    expect(model.latitude, 38.429270);
    expect(model.longitude, 27.195993);
    expect(model.source, 'izmir_open_api');
    expect(model.isVerified, isTrue);
    expect(model.dutyStart, DateTime.utc(2026, 8, 1, 5));
    expect(model.dutyEnd, DateTime.utc(2026, 8, 2, 5));
    expect(model.lastVerifiedAt, DateTime.utc(2026, 8, 1, 12));
    expect(model.id, startsWith('izmir-'));
  });

  test('resmî dokümandaki olası ters koordinat sırasını da düzeltir', () async {
    when(() => dio.get<Object>('')).thenAnswer(
      (_) async =>
          _response([_record(locationX: '27.195993', locationY: '38.429270')]),
    );

    final model = (await source.getDutyPharmacies(city: 'İzmir')).single;
    expect(model.latitude, 38.429270);
    expect(model.longitude, 27.195993);
  });

  test('idarî ilçe seçimini belediyenin nöbet bölgelerine uygular', () async {
    when(() => dio.get<Object>('')).thenAnswer(
      (_) async => _response([
        _record(name: 'BORNOVA ECZANESİ', region: 'ÇAMDİBİ'),
        _record(name: 'BUCA ECZANESİ', region: 'ŞİRİNYER'),
      ]),
    );

    final result = await source.getDutyPharmacies(
      city: 'izmir',
      district: 'Bornova',
    );

    expect(result, hasLength(1));
    expect(result.single.name, 'BORNOVA ECZANESİ');
  });

  test('İzmir dışındaki şehir için ağa çıkmadan boş döner', () async {
    final result = await source.getDutyPharmacies(city: 'Ankara');

    expect(result, isEmpty);
    verifyNever(() => dio.get<Object>(''));
  });

  test('istenen tarih API hizmet tarihiyle uyuşmuyorsa boş döner', () async {
    when(
      () => dio.get<Object>(''),
    ).thenAnswer((_) async => _response([_record()]));

    final result = await source.getDutyPharmacies(
      city: 'İzmir',
      date: DateTime(2026, 8, 2),
    );

    expect(result, isEmpty);
  });

  test('beklenmeyen yanıt şekli sunucu hatasına dönüşür', () async {
    when(
      () => dio.get<Object>(''),
    ).thenAnswer((_) async => _response({'items': <Object>[]}));

    expect(
      () => source.getDutyPharmacies(city: 'İzmir'),
      throwsA(isA<ServerException>()),
    );
  });

  test('dolu ama okunamayan kayıt listesi şema hatası verir', () async {
    when(() => dio.get<Object>('')).thenAnswer(
      (_) async => _response([_record(locationX: '0', locationY: '0')]),
    );

    expect(
      () => source.getDutyPharmacies(city: 'İzmir'),
      throwsA(isA<ServerException>()),
    );
  });

  const runLiveTest = bool.fromEnvironment('RUN_IZMIR_LIVE_TEST');
  test(
    'resmî canlı endpoint uygulama veri kaynağı üzerinden okunur',
    () async {
      final liveSource = IzmirOpenApiPharmacyDutyDataSource(
        createDioClient(
          baseUrl: 'https://openapi.izmir.bel.tr/api/ibb/nobetcieczaneler',
        ),
      );

      final result = await liveSource.getDutyPharmacies(city: 'İzmir');

      expect(result, isNotEmpty);
      expect(result.every((item) => item.city == 'İzmir'), isTrue);
      expect(result.every((item) => item.source == 'izmir_open_api'), isTrue);
    },
    skip: runLiveTest ? false : 'RUN_IZMIR_LIVE_TEST etkin değil',
  );
}
