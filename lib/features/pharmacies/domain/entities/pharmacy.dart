import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/utils/duty_time_utils.dart';

part 'pharmacy.freezed.dart';

/// Coğrafi koordinat.
@freezed
abstract class GeoPoint with _$GeoPoint {
  const factory GeoPoint({
    required double latitude,
    required double longitude,
  }) = _GeoPoint;
}

/// Bir nöbetin başlangıç ve bitiş anları.
@freezed
abstract class DutyWindow with _$DutyWindow {
  const factory DutyWindow({required DateTime start, required DateTime end}) =
      _DutyWindow;
}

/// Nöbetçi eczane domain varlığı.
@freezed
abstract class Pharmacy with _$Pharmacy {
  const Pharmacy._();

  const factory Pharmacy({
    required String id,
    required String name,
    required String phone,
    required String address,
    required String city,
    required String district,
    required GeoPoint location,
    String? photoUrl,
    required String source,
    @Default(false) bool isVerified,
    required DutyWindow duty,

    /// Kaydın kaynağında en son doğrulandığı an (yerel saat); bilinmiyorsa null.
    DateTime? lastVerifiedAt,
  }) = _Pharmacy;

  /// Verilen anda nöbet penceresi içinde mi?
  bool isOnDutyAt(DateTime now) =>
      isWithinDutyWindow(start: duty.start, end: duty.end, now: now);

  /// Nöbet henüz başlamadı mı?
  bool isDutyUpcomingAt(DateTime now) => now.isBefore(duty.start);
}

/// Sunum katmanı için mesafe bilgisi eklenmiş eczane.
///
/// [travelDuration] yalnızca gerçek bir rota sağlayıcısı yapılandırıldığında
/// dolar; aksi halde `null` kalır ve arayüzde süre gösterilmez.
@freezed
abstract class PharmacyWithDistance with _$PharmacyWithDistance {
  const factory PharmacyWithDistance({
    required Pharmacy pharmacy,
    double? distanceMeters,
    Duration? travelDuration,
  }) = _PharmacyWithDistance;
}
