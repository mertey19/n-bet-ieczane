// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pharmacy_duty_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_PharmacyDutyModel _$PharmacyDutyModelFromJson(Map<String, dynamic> json) =>
    _PharmacyDutyModel(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      address: json['address'] as String,
      city: json['city'] as String,
      district: json['district'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      photoUrl: json['photo_url'] as String?,
      source: json['source'] as String? ?? 'unknown',
      isVerified: json['is_verified'] as bool? ?? false,
      dutyStart: DateTime.parse(json['duty_start'] as String),
      dutyEnd: DateTime.parse(json['duty_end'] as String),
      lastVerifiedAt: json['last_verified_at'] == null
          ? null
          : DateTime.parse(json['last_verified_at'] as String),
    );

Map<String, dynamic> _$PharmacyDutyModelToJson(_PharmacyDutyModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'phone': instance.phone,
      'address': instance.address,
      'city': instance.city,
      'district': instance.district,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'photo_url': instance.photoUrl,
      'source': instance.source,
      'is_verified': instance.isVerified,
      'duty_start': instance.dutyStart.toIso8601String(),
      'duty_end': instance.dutyEnd.toIso8601String(),
      'last_verified_at': instance.lastVerifiedAt?.toIso8601String(),
    };
