import 'package:freezed_annotation/freezed_annotation.dart';

part 'pharmacy_duty_model.freezed.dart';
part 'pharmacy_duty_model.g.dart';

/// API/veritabanı satırını temsil eden veri modeli.
///
/// Domain katmanındaki [Pharmacy] varlığından ayrıdır; alan adları backend
/// sözleşmesine (snake_case) göre eşlenir. Kaynak değiştiğinde yalnızca bu
/// model ve mapper güncellenir, arayüz etkilenmez.
@freezed
abstract class PharmacyDutyModel with _$PharmacyDutyModel {
  const factory PharmacyDutyModel({
    required String id,
    required String name,
    required String phone,
    required String address,
    required String city,
    required String district,
    required double latitude,
    required double longitude,
    @JsonKey(name: 'photo_url') String? photoUrl,
    @Default('unknown') String source,
    @JsonKey(name: 'is_verified') @Default(false) bool isVerified,
    @JsonKey(name: 'duty_start') required DateTime dutyStart,
    @JsonKey(name: 'duty_end') required DateTime dutyEnd,
    @JsonKey(name: 'last_verified_at') DateTime? lastVerifiedAt,
  }) = _PharmacyDutyModel;

  factory PharmacyDutyModel.fromJson(Map<String, dynamic> json) =>
      _$PharmacyDutyModelFromJson(json);
}
