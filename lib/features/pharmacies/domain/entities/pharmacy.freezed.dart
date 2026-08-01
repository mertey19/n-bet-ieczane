// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pharmacy.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GeoPoint {

 double get latitude; double get longitude;
/// Create a copy of GeoPoint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeoPointCopyWith<GeoPoint> get copyWith => _$GeoPointCopyWithImpl<GeoPoint>(this as GeoPoint, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeoPoint&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}


@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'GeoPoint(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class $GeoPointCopyWith<$Res>  {
  factory $GeoPointCopyWith(GeoPoint value, $Res Function(GeoPoint) _then) = _$GeoPointCopyWithImpl;
@useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class _$GeoPointCopyWithImpl<$Res>
    implements $GeoPointCopyWith<$Res> {
  _$GeoPointCopyWithImpl(this._self, this._then);

  final GeoPoint _self;
  final $Res Function(GeoPoint) _then;

/// Create a copy of GeoPoint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_self.copyWith(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [GeoPoint].
extension GeoPointPatterns on GeoPoint {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeoPoint value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeoPoint() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeoPoint value)  $default,){
final _that = this;
switch (_that) {
case _GeoPoint():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeoPoint value)?  $default,){
final _that = this;
switch (_that) {
case _GeoPoint() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double latitude,  double longitude)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeoPoint() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double latitude,  double longitude)  $default,) {final _that = this;
switch (_that) {
case _GeoPoint():
return $default(_that.latitude,_that.longitude);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double latitude,  double longitude)?  $default,) {final _that = this;
switch (_that) {
case _GeoPoint() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return null;

}
}

}

/// @nodoc


class _GeoPoint implements GeoPoint {
  const _GeoPoint({required this.latitude, required this.longitude});
  

@override final  double latitude;
@override final  double longitude;

/// Create a copy of GeoPoint
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeoPointCopyWith<_GeoPoint> get copyWith => __$GeoPointCopyWithImpl<_GeoPoint>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeoPoint&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}


@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);

@override
String toString() {
  return 'GeoPoint(latitude: $latitude, longitude: $longitude)';
}


}

/// @nodoc
abstract mixin class _$GeoPointCopyWith<$Res> implements $GeoPointCopyWith<$Res> {
  factory _$GeoPointCopyWith(_GeoPoint value, $Res Function(_GeoPoint) _then) = __$GeoPointCopyWithImpl;
@override @useResult
$Res call({
 double latitude, double longitude
});




}
/// @nodoc
class __$GeoPointCopyWithImpl<$Res>
    implements _$GeoPointCopyWith<$Res> {
  __$GeoPointCopyWithImpl(this._self, this._then);

  final _GeoPoint _self;
  final $Res Function(_GeoPoint) _then;

/// Create a copy of GeoPoint
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latitude = null,Object? longitude = null,}) {
  return _then(_GeoPoint(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc
mixin _$DutyWindow {

 DateTime get start; DateTime get end;
/// Create a copy of DutyWindow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DutyWindowCopyWith<DutyWindow> get copyWith => _$DutyWindowCopyWithImpl<DutyWindow>(this as DutyWindow, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DutyWindow&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}


@override
int get hashCode => Object.hash(runtimeType,start,end);

@override
String toString() {
  return 'DutyWindow(start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class $DutyWindowCopyWith<$Res>  {
  factory $DutyWindowCopyWith(DutyWindow value, $Res Function(DutyWindow) _then) = _$DutyWindowCopyWithImpl;
@useResult
$Res call({
 DateTime start, DateTime end
});




}
/// @nodoc
class _$DutyWindowCopyWithImpl<$Res>
    implements $DutyWindowCopyWith<$Res> {
  _$DutyWindowCopyWithImpl(this._self, this._then);

  final DutyWindow _self;
  final $Res Function(DutyWindow) _then;

/// Create a copy of DutyWindow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? end = null,}) {
  return _then(_self.copyWith(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [DutyWindow].
extension DutyWindowPatterns on DutyWindow {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DutyWindow value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DutyWindow() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DutyWindow value)  $default,){
final _that = this;
switch (_that) {
case _DutyWindow():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DutyWindow value)?  $default,){
final _that = this;
switch (_that) {
case _DutyWindow() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start,  DateTime end)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DutyWindow() when $default != null:
return $default(_that.start,_that.end);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start,  DateTime end)  $default,) {final _that = this;
switch (_that) {
case _DutyWindow():
return $default(_that.start,_that.end);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start,  DateTime end)?  $default,) {final _that = this;
switch (_that) {
case _DutyWindow() when $default != null:
return $default(_that.start,_that.end);case _:
  return null;

}
}

}

/// @nodoc


class _DutyWindow implements DutyWindow {
  const _DutyWindow({required this.start, required this.end});
  

@override final  DateTime start;
@override final  DateTime end;

/// Create a copy of DutyWindow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DutyWindowCopyWith<_DutyWindow> get copyWith => __$DutyWindowCopyWithImpl<_DutyWindow>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DutyWindow&&(identical(other.start, start) || other.start == start)&&(identical(other.end, end) || other.end == end));
}


@override
int get hashCode => Object.hash(runtimeType,start,end);

@override
String toString() {
  return 'DutyWindow(start: $start, end: $end)';
}


}

/// @nodoc
abstract mixin class _$DutyWindowCopyWith<$Res> implements $DutyWindowCopyWith<$Res> {
  factory _$DutyWindowCopyWith(_DutyWindow value, $Res Function(_DutyWindow) _then) = __$DutyWindowCopyWithImpl;
@override @useResult
$Res call({
 DateTime start, DateTime end
});




}
/// @nodoc
class __$DutyWindowCopyWithImpl<$Res>
    implements _$DutyWindowCopyWith<$Res> {
  __$DutyWindowCopyWithImpl(this._self, this._then);

  final _DutyWindow _self;
  final $Res Function(_DutyWindow) _then;

/// Create a copy of DutyWindow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? end = null,}) {
  return _then(_DutyWindow(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,end: null == end ? _self.end : end // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

/// @nodoc
mixin _$Pharmacy {

 String get id; String get name; String get phone; String get address; String get city; String get district; GeoPoint get location; String? get photoUrl; String get source; bool get isVerified; DutyWindow get duty;/// Kaydın kaynağında en son doğrulandığı an (yerel saat); bilinmiyorsa null.
 DateTime? get lastVerifiedAt;
/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PharmacyCopyWith<Pharmacy> get copyWith => _$PharmacyCopyWithImpl<Pharmacy>(this as Pharmacy, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Pharmacy&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.location, location) || other.location == location)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.source, source) || other.source == source)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.duty, duty) || other.duty == duty)&&(identical(other.lastVerifiedAt, lastVerifiedAt) || other.lastVerifiedAt == lastVerifiedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,phone,address,city,district,location,photoUrl,source,isVerified,duty,lastVerifiedAt);

@override
String toString() {
  return 'Pharmacy(id: $id, name: $name, phone: $phone, address: $address, city: $city, district: $district, location: $location, photoUrl: $photoUrl, source: $source, isVerified: $isVerified, duty: $duty, lastVerifiedAt: $lastVerifiedAt)';
}


}

/// @nodoc
abstract mixin class $PharmacyCopyWith<$Res>  {
  factory $PharmacyCopyWith(Pharmacy value, $Res Function(Pharmacy) _then) = _$PharmacyCopyWithImpl;
@useResult
$Res call({
 String id, String name, String phone, String address, String city, String district, GeoPoint location, String? photoUrl, String source, bool isVerified, DutyWindow duty, DateTime? lastVerifiedAt
});


$GeoPointCopyWith<$Res> get location;$DutyWindowCopyWith<$Res> get duty;

}
/// @nodoc
class _$PharmacyCopyWithImpl<$Res>
    implements $PharmacyCopyWith<$Res> {
  _$PharmacyCopyWithImpl(this._self, this._then);

  final Pharmacy _self;
  final $Res Function(Pharmacy) _then;

/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? phone = null,Object? address = null,Object? city = null,Object? district = null,Object? location = null,Object? photoUrl = freezed,Object? source = null,Object? isVerified = null,Object? duty = null,Object? lastVerifiedAt = freezed,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as GeoPoint,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,duty: null == duty ? _self.duty : duty // ignore: cast_nullable_to_non_nullable
as DutyWindow,lastVerifiedAt: freezed == lastVerifiedAt ? _self.lastVerifiedAt : lastVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GeoPointCopyWith<$Res> get location {
  
  return $GeoPointCopyWith<$Res>(_self.location, (value) {
    return _then(_self.copyWith(location: value));
  });
}/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DutyWindowCopyWith<$Res> get duty {
  
  return $DutyWindowCopyWith<$Res>(_self.duty, (value) {
    return _then(_self.copyWith(duty: value));
  });
}
}


/// Adds pattern-matching-related methods to [Pharmacy].
extension PharmacyPatterns on Pharmacy {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Pharmacy value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Pharmacy() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Pharmacy value)  $default,){
final _that = this;
switch (_that) {
case _Pharmacy():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Pharmacy value)?  $default,){
final _that = this;
switch (_that) {
case _Pharmacy() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String phone,  String address,  String city,  String district,  GeoPoint location,  String? photoUrl,  String source,  bool isVerified,  DutyWindow duty,  DateTime? lastVerifiedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Pharmacy() when $default != null:
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.location,_that.photoUrl,_that.source,_that.isVerified,_that.duty,_that.lastVerifiedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String phone,  String address,  String city,  String district,  GeoPoint location,  String? photoUrl,  String source,  bool isVerified,  DutyWindow duty,  DateTime? lastVerifiedAt)  $default,) {final _that = this;
switch (_that) {
case _Pharmacy():
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.location,_that.photoUrl,_that.source,_that.isVerified,_that.duty,_that.lastVerifiedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String phone,  String address,  String city,  String district,  GeoPoint location,  String? photoUrl,  String source,  bool isVerified,  DutyWindow duty,  DateTime? lastVerifiedAt)?  $default,) {final _that = this;
switch (_that) {
case _Pharmacy() when $default != null:
return $default(_that.id,_that.name,_that.phone,_that.address,_that.city,_that.district,_that.location,_that.photoUrl,_that.source,_that.isVerified,_that.duty,_that.lastVerifiedAt);case _:
  return null;

}
}

}

/// @nodoc


class _Pharmacy extends Pharmacy {
  const _Pharmacy({required this.id, required this.name, required this.phone, required this.address, required this.city, required this.district, required this.location, this.photoUrl, required this.source, this.isVerified = false, required this.duty, this.lastVerifiedAt}): super._();
  

@override final  String id;
@override final  String name;
@override final  String phone;
@override final  String address;
@override final  String city;
@override final  String district;
@override final  GeoPoint location;
@override final  String? photoUrl;
@override final  String source;
@override@JsonKey() final  bool isVerified;
@override final  DutyWindow duty;
/// Kaydın kaynağında en son doğrulandığı an (yerel saat); bilinmiyorsa null.
@override final  DateTime? lastVerifiedAt;

/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PharmacyCopyWith<_Pharmacy> get copyWith => __$PharmacyCopyWithImpl<_Pharmacy>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Pharmacy&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.phone, phone) || other.phone == phone)&&(identical(other.address, address) || other.address == address)&&(identical(other.city, city) || other.city == city)&&(identical(other.district, district) || other.district == district)&&(identical(other.location, location) || other.location == location)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.source, source) || other.source == source)&&(identical(other.isVerified, isVerified) || other.isVerified == isVerified)&&(identical(other.duty, duty) || other.duty == duty)&&(identical(other.lastVerifiedAt, lastVerifiedAt) || other.lastVerifiedAt == lastVerifiedAt));
}


@override
int get hashCode => Object.hash(runtimeType,id,name,phone,address,city,district,location,photoUrl,source,isVerified,duty,lastVerifiedAt);

@override
String toString() {
  return 'Pharmacy(id: $id, name: $name, phone: $phone, address: $address, city: $city, district: $district, location: $location, photoUrl: $photoUrl, source: $source, isVerified: $isVerified, duty: $duty, lastVerifiedAt: $lastVerifiedAt)';
}


}

/// @nodoc
abstract mixin class _$PharmacyCopyWith<$Res> implements $PharmacyCopyWith<$Res> {
  factory _$PharmacyCopyWith(_Pharmacy value, $Res Function(_Pharmacy) _then) = __$PharmacyCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String phone, String address, String city, String district, GeoPoint location, String? photoUrl, String source, bool isVerified, DutyWindow duty, DateTime? lastVerifiedAt
});


@override $GeoPointCopyWith<$Res> get location;@override $DutyWindowCopyWith<$Res> get duty;

}
/// @nodoc
class __$PharmacyCopyWithImpl<$Res>
    implements _$PharmacyCopyWith<$Res> {
  __$PharmacyCopyWithImpl(this._self, this._then);

  final _Pharmacy _self;
  final $Res Function(_Pharmacy) _then;

/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? phone = null,Object? address = null,Object? city = null,Object? district = null,Object? location = null,Object? photoUrl = freezed,Object? source = null,Object? isVerified = null,Object? duty = null,Object? lastVerifiedAt = freezed,}) {
  return _then(_Pharmacy(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,phone: null == phone ? _self.phone : phone // ignore: cast_nullable_to_non_nullable
as String,address: null == address ? _self.address : address // ignore: cast_nullable_to_non_nullable
as String,city: null == city ? _self.city : city // ignore: cast_nullable_to_non_nullable
as String,district: null == district ? _self.district : district // ignore: cast_nullable_to_non_nullable
as String,location: null == location ? _self.location : location // ignore: cast_nullable_to_non_nullable
as GeoPoint,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as String,isVerified: null == isVerified ? _self.isVerified : isVerified // ignore: cast_nullable_to_non_nullable
as bool,duty: null == duty ? _self.duty : duty // ignore: cast_nullable_to_non_nullable
as DutyWindow,lastVerifiedAt: freezed == lastVerifiedAt ? _self.lastVerifiedAt : lastVerifiedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GeoPointCopyWith<$Res> get location {
  
  return $GeoPointCopyWith<$Res>(_self.location, (value) {
    return _then(_self.copyWith(location: value));
  });
}/// Create a copy of Pharmacy
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DutyWindowCopyWith<$Res> get duty {
  
  return $DutyWindowCopyWith<$Res>(_self.duty, (value) {
    return _then(_self.copyWith(duty: value));
  });
}
}

/// @nodoc
mixin _$PharmacyWithDistance {

 Pharmacy get pharmacy; double? get distanceMeters; Duration? get travelDuration;
/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PharmacyWithDistanceCopyWith<PharmacyWithDistance> get copyWith => _$PharmacyWithDistanceCopyWithImpl<PharmacyWithDistance>(this as PharmacyWithDistance, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PharmacyWithDistance&&(identical(other.pharmacy, pharmacy) || other.pharmacy == pharmacy)&&(identical(other.distanceMeters, distanceMeters) || other.distanceMeters == distanceMeters)&&(identical(other.travelDuration, travelDuration) || other.travelDuration == travelDuration));
}


@override
int get hashCode => Object.hash(runtimeType,pharmacy,distanceMeters,travelDuration);

@override
String toString() {
  return 'PharmacyWithDistance(pharmacy: $pharmacy, distanceMeters: $distanceMeters, travelDuration: $travelDuration)';
}


}

/// @nodoc
abstract mixin class $PharmacyWithDistanceCopyWith<$Res>  {
  factory $PharmacyWithDistanceCopyWith(PharmacyWithDistance value, $Res Function(PharmacyWithDistance) _then) = _$PharmacyWithDistanceCopyWithImpl;
@useResult
$Res call({
 Pharmacy pharmacy, double? distanceMeters, Duration? travelDuration
});


$PharmacyCopyWith<$Res> get pharmacy;

}
/// @nodoc
class _$PharmacyWithDistanceCopyWithImpl<$Res>
    implements $PharmacyWithDistanceCopyWith<$Res> {
  _$PharmacyWithDistanceCopyWithImpl(this._self, this._then);

  final PharmacyWithDistance _self;
  final $Res Function(PharmacyWithDistance) _then;

/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pharmacy = null,Object? distanceMeters = freezed,Object? travelDuration = freezed,}) {
  return _then(_self.copyWith(
pharmacy: null == pharmacy ? _self.pharmacy : pharmacy // ignore: cast_nullable_to_non_nullable
as Pharmacy,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as double?,travelDuration: freezed == travelDuration ? _self.travelDuration : travelDuration // ignore: cast_nullable_to_non_nullable
as Duration?,
  ));
}
/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PharmacyCopyWith<$Res> get pharmacy {
  
  return $PharmacyCopyWith<$Res>(_self.pharmacy, (value) {
    return _then(_self.copyWith(pharmacy: value));
  });
}
}


/// Adds pattern-matching-related methods to [PharmacyWithDistance].
extension PharmacyWithDistancePatterns on PharmacyWithDistance {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PharmacyWithDistance value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PharmacyWithDistance() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PharmacyWithDistance value)  $default,){
final _that = this;
switch (_that) {
case _PharmacyWithDistance():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PharmacyWithDistance value)?  $default,){
final _that = this;
switch (_that) {
case _PharmacyWithDistance() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Pharmacy pharmacy,  double? distanceMeters,  Duration? travelDuration)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PharmacyWithDistance() when $default != null:
return $default(_that.pharmacy,_that.distanceMeters,_that.travelDuration);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Pharmacy pharmacy,  double? distanceMeters,  Duration? travelDuration)  $default,) {final _that = this;
switch (_that) {
case _PharmacyWithDistance():
return $default(_that.pharmacy,_that.distanceMeters,_that.travelDuration);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Pharmacy pharmacy,  double? distanceMeters,  Duration? travelDuration)?  $default,) {final _that = this;
switch (_that) {
case _PharmacyWithDistance() when $default != null:
return $default(_that.pharmacy,_that.distanceMeters,_that.travelDuration);case _:
  return null;

}
}

}

/// @nodoc


class _PharmacyWithDistance implements PharmacyWithDistance {
  const _PharmacyWithDistance({required this.pharmacy, this.distanceMeters, this.travelDuration});
  

@override final  Pharmacy pharmacy;
@override final  double? distanceMeters;
@override final  Duration? travelDuration;

/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PharmacyWithDistanceCopyWith<_PharmacyWithDistance> get copyWith => __$PharmacyWithDistanceCopyWithImpl<_PharmacyWithDistance>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PharmacyWithDistance&&(identical(other.pharmacy, pharmacy) || other.pharmacy == pharmacy)&&(identical(other.distanceMeters, distanceMeters) || other.distanceMeters == distanceMeters)&&(identical(other.travelDuration, travelDuration) || other.travelDuration == travelDuration));
}


@override
int get hashCode => Object.hash(runtimeType,pharmacy,distanceMeters,travelDuration);

@override
String toString() {
  return 'PharmacyWithDistance(pharmacy: $pharmacy, distanceMeters: $distanceMeters, travelDuration: $travelDuration)';
}


}

/// @nodoc
abstract mixin class _$PharmacyWithDistanceCopyWith<$Res> implements $PharmacyWithDistanceCopyWith<$Res> {
  factory _$PharmacyWithDistanceCopyWith(_PharmacyWithDistance value, $Res Function(_PharmacyWithDistance) _then) = __$PharmacyWithDistanceCopyWithImpl;
@override @useResult
$Res call({
 Pharmacy pharmacy, double? distanceMeters, Duration? travelDuration
});


@override $PharmacyCopyWith<$Res> get pharmacy;

}
/// @nodoc
class __$PharmacyWithDistanceCopyWithImpl<$Res>
    implements _$PharmacyWithDistanceCopyWith<$Res> {
  __$PharmacyWithDistanceCopyWithImpl(this._self, this._then);

  final _PharmacyWithDistance _self;
  final $Res Function(_PharmacyWithDistance) _then;

/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pharmacy = null,Object? distanceMeters = freezed,Object? travelDuration = freezed,}) {
  return _then(_PharmacyWithDistance(
pharmacy: null == pharmacy ? _self.pharmacy : pharmacy // ignore: cast_nullable_to_non_nullable
as Pharmacy,distanceMeters: freezed == distanceMeters ? _self.distanceMeters : distanceMeters // ignore: cast_nullable_to_non_nullable
as double?,travelDuration: freezed == travelDuration ? _self.travelDuration : travelDuration // ignore: cast_nullable_to_non_nullable
as Duration?,
  ));
}

/// Create a copy of PharmacyWithDistance
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PharmacyCopyWith<$Res> get pharmacy {
  
  return $PharmacyCopyWith<$Res>(_self.pharmacy, (value) {
    return _then(_self.copyWith(pharmacy: value));
  });
}
}

// dart format on
