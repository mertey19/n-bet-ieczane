// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pharmacy_duty_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PharmacyDutyModel {

 String get id; String get name; String get phone; String get address; String get city; String get district; double get latitude; double get longitude;@JsonKey(name: 'photo_url') String? get photoUrl; String get source;@JsonKey(name: 'is_verified') bool get isVerified;@JsonKey(name: 'duty_start') DateTime get dutyStart;@JsonKey(name: 'duty_end') DateTime get dutyEnd;@JsonKey(name: 'last_verified_at') DateTime? get lastVerifiedAt;
/// Create a copy of PharmacyDutyModel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PharmacyDutyModelCopyWith<PharmacyDutyModel> get copyWith => _$PharmacyDutyModelCopyWithImpl<PharmacyDutyModel>(this as PharmacyDutyModel, _$identity);

  /// Serializes this PharmacyDutyModel to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PharmacyDutyModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.source, source) || other.source == source)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.dutyStart, dutyStart) || other.dutyStart == dutyStart)&&(identical(other.dutyEnd, dutyEnd) || other.dutyEnd == dutyEnd)&&(identical(other.lastVerifiedAt, lastVerifiedAt) || other.lastVerifiedAt == lastVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,phone,address,city,district,latitude,longitude,photoUrl,source,isVerified,dutyStart,dutyEnd,lastVerifiedAt);

@override
String toString() {
  return 'PharmacyDutyModel(id: $id, name: $name, phone: $phone, address: $address, city: $city, district: $district, latitude: $latitude, longitude: $longitude, photoUrl: $photoUrl, source: $source, isVerified: $isVerified, dutyStart: $dutyStart, dutyEnd: $dutyEnd, lastVerifiedAt: $lastVerifiedAt)';
}


}

/// @nodoc
abstract mixin class $PharmacyDutyModelCopyWith<$Res>  {
  factory $PharmacyDutyModelCopyWith(PharmacyDutyModel value, $Res Function(PharmacyDutyModel) _then) = _$PharmacyDutyModelCopyWithImpl;
@useResult
$Res call({
 String id, String name, String phone, String address, String city, String district, double latitude, double longitude,@JsonKey(name: 'photo_url') String? photoUrl, String source,@JsonKey(name: 'is_verified') bool isVerified,@JsonKey(name: 'duty_start') DateTime dutyStart,@JsonKey(name: 'duty_end') DateTime dutyEnd,@JsonKey(name: 'last_verified_at') DateTime? lastVerifiedAt
});




}
/// @nodoc
class _$PharmacyDutyModelCopyWithImpl<$Res>
    implements $PharmacyDutyModelCopyWith<$Res> {
  _$PharmacyDutyModelCopyWithImpl(this._self, this._then);

  final PharmacyDutyModel _self;
  final $Res Function(PharmacyDutyModel) _then;

/// Create a copy of PharmacyDutyModel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? phone = null,Object? address = null,Object? city = null,Object? district = null,Object? latitude = null,Object? longitude = null,Object? photoUrl = freezed,Object? source = null,Object? isVerified = null,Object? dutyStart = null,Object? dutyEnd = null,Object? lastVerifiedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,dutyStart: null == dutyStart ? _self.dutyStart : dutyStart // ignore: cast_nullable_to_non_nullable
as DateTime,dutyEnd: null == dutyEnd ? _self.dutyEnd : dutyEnd // ignore: cast_nullable_to_non_nullable
as DateTime,lastVerifiedAt: freezed == lastVerifiedAt ? _self.lastVerifiedAt : lastVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PharmacyDutyModel].
extension PharmacyDutyModelPatterns on PharmacyDutyModel {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PharmacyDutyModel value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PharmacyDutyModel() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PharmacyDutyModel value)  $default,){
final _that = this;
switch (_that) {
case _PharmacyDutyModel():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PharmacyDutyModel value)?  $default,){
final _that = this;
switch (_that) {
case _PharmacyDutyModel() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String phone,  String address,  String city,  String district,  double latitude,  double longitude, @JsonKey(name: 'photo_url')  String? photoUrl,  String source, @JsonKey(name: 'is_verified')  bool isVerified, @JsonKey(name: 'duty_start')  DateTime dutyStart, @JsonKey(name: 'duty_end')  DateTime dutyEnd, @JsonKey(name: 'last_verified_at')  DateTime? lastVerifiedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PharmacyDutyModel() when $default != null:
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.latitude,_that.longitude,_that.photoUrl,_that.source,_that.isVerified,_that.dutyStart,_that.dutyEnd,_that.lastVerifiedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String phone,  String address,  String city,  String district,  double latitude,  double longitude, @JsonKey(name: 'photo_url')  String? photoUrl,  String source, @JsonKey(name: 'is_verified')  bool isVerified, @JsonKey(name: 'duty_start')  DateTime dutyStart, @JsonKey(name: 'duty_end')  DateTime dutyEnd, @JsonKey(name: 'last_verified_at')  DateTime? lastVerifiedAt)  $default,) {final _that = this;
switch (_that) {
case _PharmacyDutyModel():
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.latitude,_that.longitude,_that.photoUrl,_that.source,_that.isVerified,_that.dutyStart,_that.dutyEnd,_that.lastVerifiedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String phone,  String address,  String city,  String district,  double latitude,  double longitude, @JsonKey(name: 'photo_url')  String? photoUrl,  String source, @JsonKey(name: 'is_verified')  bool isVerified, @JsonKey(name: 'duty_start')  DateTime dutyStart, @JsonKey(name: 'duty_end')  DateTime dutyEnd, @JsonKey(name: 'last_verified_at')  DateTime? lastVerifiedAt)?  $default,) {final _that = this;
switch (_that) {
case _PharmacyDutyModel() when $default != null:
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.latitude,_that.longitude,_that.photoUrl,_that.source,_that.isVerified,_that.dutyStart,_that.dutyEnd,_that.lastVerifiedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PharmacyDutyModel implements PharmacyDutyModel {
  const _PharmacyDutyModel({required this.id, required this.name, required this.phone, required this.address, required this.city, required this.district, required this.latitude, required this.longitude, @JsonKey(name: 'photo_url') this.photoUrl, this.source = 'unknown', @JsonKey(name: 'is_verified') this.isVerified = false, @JsonKey(name: 'duty_start') required this.dutyStart, @JsonKey(name: 'duty_end') required this.dutyEnd, @JsonKey(name: 'last_verified_at') this.lastVerifiedAt});
  factory _PharmacyDutyModel.fromJson(Map<String, dynamic> json) => _$PharmacyDutyModelFromJson(json);

@override final  String id;
@override final  String name;
@override final  String phone;
@override final  String address;
@override final  String city;
@override final  String district;
@override final  double latitude;
@override final  double longitude;
@override@JsonKey(name: 'photo_url') final  String? photoUrl;
@override@JsonKey() final  String source;
@override@JsonKey(name: 'is_verified') final  bool isVerified;
@override@JsonKey(name: 'duty_start') final  DateTime dutyStart;
@override@JsonKey(name: 'duty_end') final  DateTime dutyEnd;
@override@JsonKey(name: 'last_verified_at') final  DateTime? lastVerifiedAt;

/// Create a copy of PharmacyDutyModel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PharmacyDutyModelCopyWith<_PharmacyDutyModel> get copyWith => __$PharmacyDutyModelCopyWithImpl<_PharmacyDutyModel>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PharmacyDutyModelToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PharmacyDutyModel&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.source, source) || other.source == source)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.dutyStart, dutyStart) || other.dutyStart == dutyStart)&&(identical(other.dutyEnd, dutyEnd) || other.dutyEnd == dutyEnd)&&(identical(other.lastVerifiedAt, lastVerifiedAt) || other.lastVerifiedAt == lastVerifiedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,phone,address,city,district,latitude,longitude,photoUrl,source,isVerified,dutyStart,dutyEnd,lastVerifiedAt);

@override
String toString() {
  return 'PharmacyDutyModel(id: $id, name: $name, phone: $phone, address: $address, city: $city, district: $district, latitude: $latitude, longitude: $longitude, photoUrl: $photoUrl, source: $source, isVerified: $isVerified, dutyStart: $dutyStart, dutyEnd: $dutyEnd, lastVerifiedAt: $lastVerifiedAt)';
}


}

/// @nodoc
abstract mixin class _$PharmacyDutyModelCopyWith<$Res> implements $PharmacyDutyModelCopyWith<$Res> {
  factory _$PharmacyDutyModelCopyWith(_PharmacyDutyModel value, $Res Function(_PharmacyDutyModel) _then) = __$PharmacyDutyModelCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String phone, String address, String city, String district, double latitude, double longitude,@JsonKey(name: 'photo_url') String? photoUrl, String source,@JsonKey(name: 'is_verified') bool isVerified,@JsonKey(name: 'duty_start') DateTime dutyStart,@JsonKey(name: 'duty_end') DateTime dutyEnd,@JsonKey(name: 'last_verified_at') DateTime? lastVerifiedAt
});




}
/// @nodoc
class __$PharmacyDutyModelCopyWithImpl<$Res>
    implements _$PharmacyDutyModelCopyWith<$Res> {
  __$PharmacyDutyModelCopyWithImpl(this._self, this._then);

  final _PharmacyDutyModel _self;
  final $Res Function(_PharmacyDutyModel) _then;

/// Create a copy of PharmacyDutyModel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? phone = null,Object? address = null,Object? city = null,Object? district = null,Object? latitude = null,Object? longitude = null,Object? photoUrl = freezed,Object? source = null,Object? isVerified = null,Object? dutyStart = null,Object? dutyEnd = null,Object? lastVerifiedAt = freezed,}) {
  return _then(_PharmacyDutyModel(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,dutyStart: null == dutyStart ? _self.dutyStart : dutyStart // ignore: cast_nullable_to_non_nullable
as DateTime,dutyEnd: null == dutyEnd ? _self.dutyEnd : dutyEnd // ignore: cast_nullable_to_non_nullable
as DateTime,lastVerifiedAt: freezed == lastVerifiedAt ? _self.lastVerifiedAt : lastVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
