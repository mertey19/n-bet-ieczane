import 'dart:math' as math;

import 'package:intl/intl.dart';

/// Dünya yarıçapı (metre) — WGS84 ortalama değeri.
const double _earthRadiusMeters = 6371000;

/// İki koordinat arasındaki kuş uçuşu (haversine) mesafeyi metre döndürür.
double haversineDistanceMeters({
  required double startLatitude,
  required double startLongitude,
  required double endLatitude,
  required double endLongitude,
}) {
  final dLat = _degToRad(endLatitude - startLatitude);
  final dLon = _degToRad(endLongitude - startLongitude);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(_degToRad(startLatitude)) *
          math.cos(_degToRad(endLatitude)) *
          math.pow(math.sin(dLon / 2), 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return _earthRadiusMeters * c;
}

double _degToRad(double degrees) => degrees * math.pi / 180;

/// Mesafeyi kullanıcı dostu biçimde yazar:
/// 1 km altı metre ("850 m"), üzeri kilometre ("2,3 km"; 100 km üstü "132 km").
String formatDistance(double meters, {String locale = 'tr'}) {
  if (meters < 0) meters = 0;
  if (meters < 1000) {
    return '${meters.round()} m';
  }
  final km = meters / 1000;
  final digits = km >= 100 ? 0 : 1;
  final formatted = NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: digits,
  ).format(km);
  return '$formatted km';
}
