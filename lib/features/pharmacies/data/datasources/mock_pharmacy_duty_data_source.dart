import '../../../../core/config/app_config.dart';
import '../../../location/data/turkey_provinces.dart';
import '../models/pharmacy_duty_model.dart';
import 'pharmacy_duty_data_source.dart';

/// Nöbet penceresi türü.
enum _DutyKind { fullDay, night }

/// Tek bir sahte eczane şablonu.
class _MockTemplate {
  const _MockTemplate({
    required this.name,
    required this.latOffset,
    required this.lngOffset,
    required this.kind,
    this.isVerified = false,
  });

  final String name;
  final double latOffset;
  final double lngOffset;
  final _DutyKind kind;
  final bool isVerified;
}

/// Gerçekçi fakat tamamen kurgusal demo verisi üreten kaynak.
///
/// Seçilen ilin merkez koordinatı etrafında deterministik konumlar üretir;
/// böylece uygulama her şehirde anlamlı mesafelerle çalışır. Veriler
/// KURGUSALDIR ve arayüzde "Demo veri" etiketiyle sunulur; gerçek nöbet
/// bilgisi olarak gösterilmez.
class MockPharmacyDutyDataSource implements PharmacyDutyDataSource {
  MockPharmacyDutyDataSource({Duration? delay, DateTime Function()? clock})
    : _delay = delay ?? AppConfig.mockNetworkDelay,
      _clock = clock ?? DateTime.now;

  final Duration _delay;
  final DateTime Function() _clock;

  /// Açıkça kurgusal adlar; gerçek işletme adı kullanılmaz.
  static const List<_MockTemplate> _templates = [
    _MockTemplate(
      name: 'Merkez Demo Eczanesi',
      latOffset: 0.0035,
      lngOffset: 0.0052,
      kind: _DutyKind.fullDay,
      isVerified: true,
    ),
    _MockTemplate(
      name: 'Sağlık Demo Eczanesi',
      latOffset: -0.0061,
      lngOffset: 0.0028,
      kind: _DutyKind.night,
      isVerified: true,
    ),
    _MockTemplate(
      name: 'Umut Demo Eczanesi',
      latOffset: 0.0089,
      lngOffset: -0.0043,
      kind: _DutyKind.fullDay,
    ),
    _MockTemplate(
      name: 'Şifa Demo Eczanesi',
      latOffset: -0.0122,
      lngOffset: -0.0087,
      kind: _DutyKind.night,
      isVerified: true,
    ),
    _MockTemplate(
      name: 'Deva Demo Eczanesi',
      latOffset: 0.0164,
      lngOffset: 0.0118,
      kind: _DutyKind.fullDay,
    ),
    _MockTemplate(
      name: 'Hayat Demo Eczanesi',
      latOffset: 0.0018,
      lngOffset: -0.0151,
      kind: _DutyKind.fullDay,
      isVerified: true,
    ),
    _MockTemplate(
      name: 'Güven Demo Eczanesi',
      latOffset: -0.0196,
      lngOffset: 0.0142,
      kind: _DutyKind.night,
    ),
    _MockTemplate(
      name: 'Yıldız Demo Eczanesi',
      latOffset: 0.0231,
      lngOffset: -0.0104,
      kind: _DutyKind.fullDay,
    ),
    _MockTemplate(
      name: 'Pınar Demo Eczanesi',
      latOffset: -0.0087,
      lngOffset: -0.0223,
      kind: _DutyKind.night,
    ),
    _MockTemplate(
      name: 'Anadolu Demo Eczanesi',
      latOffset: 0.0276,
      lngOffset: 0.0195,
      kind: _DutyKind.fullDay,
      isVerified: true,
    ),
    _MockTemplate(
      name: 'Lotus Demo Eczanesi',
      latOffset: -0.0248,
      lngOffset: -0.0176,
      kind: _DutyKind.fullDay,
    ),
    _MockTemplate(
      name: 'Nilüfer Demo Eczanesi',
      latOffset: 0.0122,
      lngOffset: 0.0301,
      kind: _DutyKind.night,
    ),
    _MockTemplate(
      name: 'Çınar Demo Eczanesi',
      latOffset: -0.0324,
      lngOffset: 0.0093,
      kind: _DutyKind.fullDay,
    ),
    _MockTemplate(
      name: 'Papatya Demo Eczanesi',
      latOffset: 0.0359,
      lngOffset: -0.0267,
      kind: _DutyKind.fullDay,
    ),
  ];

  @override
  Future<List<PharmacyDutyModel>> getDutyPharmacies({
    required String city,
    String? district,
    DateTime? date,
  }) async {
    await Future<void>.delayed(_delay);
    final province = provinceByName(city);
    if (province == null) return const [];

    final now = _clock();
    final models = <PharmacyDutyModel>[];
    for (var i = 0; i < _templates.length; i++) {
      final template = _templates[i];
      final assignedDistrict =
          province.districts[i % province.districts.length];
      final window = _dutyWindow(template.kind, date, now);
      models.add(
        PharmacyDutyModel(
          id: 'demo-${province.plateCode}-$i',
          name: template.name,
          // 555 içeren numaralar kurgusaldır; gerçek bir aboneye ait değildir.
          phone:
              '0850 555 ${(10 + i).toString().padLeft(2, '0')} ${(40 + i).toString().padLeft(2, '0')}',
          address:
              'Demo Mah. Eczane Sok. No: ${i + 1}, $assignedDistrict / ${province.name}',
          city: province.name,
          district: assignedDistrict,
          latitude: province.latitude + template.latOffset,
          longitude: province.longitude + template.lngOffset,
          source: 'mock',
          isVerified: template.isVerified,
          dutyStart: window.$1,
          dutyEnd: window.$2,
          // Güncellik filtresinin demoda da anlamlı olması için kayıtların
          // doğrulama yaşı deterministik biçimde çeşitlendirilir.
          lastVerifiedAt: now.subtract(Duration(minutes: (i * 7) % 90)),
        ),
      );
    }

    if (district == null) return models;
    return [
      for (final model in models)
        if (model.district == district) model,
    ];
  }

  /// Nöbet penceresini hesaplar.
  ///
  /// Tarih verilmişse o günün nöbeti; verilmemişse "şu an" geçerli olan
  /// pencere üretilir (gece 08:30 öncesinde önceki akşamın nöbeti sürer).
  (DateTime, DateTime) _dutyWindow(
    _DutyKind kind,
    DateTime? date,
    DateTime now,
  ) {
    final reference = date ?? now;
    final day = DateTime(reference.year, reference.month, reference.day);
    switch (kind) {
      case _DutyKind.fullDay:
        return (day, day.add(const Duration(days: 1)));
      case _DutyKind.night:
        final morningEnd = day.add(const Duration(hours: 8, minutes: 30));
        if (date == null && now.isBefore(morningEnd)) {
          final previousEvening = day
              .subtract(const Duration(days: 1))
              .add(const Duration(hours: 18));
          return (previousEvening, morningEnd);
        }
        return (
          day.add(const Duration(hours: 18)),
          day.add(const Duration(days: 1, hours: 8, minutes: 30)),
        );
    }
  }
}
