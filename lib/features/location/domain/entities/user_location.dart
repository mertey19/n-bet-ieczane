/// Cihazdan alınan anlık kullanıcı konumu.
///
/// Konum varsayılan olarak kalıcı saklanmaz ve açık izin olmadan
/// backend'e gönderilmez; yalnızca mesafe hesaplama ve harita için
/// bellekte tutulur.
class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.timestamp,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;
}
