/// Koordinat geçerlilik denetimleri.
///
/// (0, 0) "null adası" değeri, kaynak sistemlerde eksik koordinatın sık
/// karşılaşılan hatalı temsilidir ve geçersiz sayılır.
bool isValidCoordinate(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return false;
  if (latitude < -90 || latitude > 90) return false;
  if (longitude < -180 || longitude > 180) return false;
  if (latitude == 0 && longitude == 0) return false;
  return true;
}
