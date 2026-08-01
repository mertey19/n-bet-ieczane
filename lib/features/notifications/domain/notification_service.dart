/// Push bildirim sağlayıcı soyutlaması.
///
/// FCM/APNs gibi bir sağlayıcı eklendiğinde bu arayüz uygulanır; uygulama
/// kodu yalnızca arayüzü bilir.
abstract class NotificationService {
  /// Sağlayıcı bu platformda/derlemede kullanılabilir mi?
  bool get isSupported;

  Future<void> initialize();

  /// Sistem bildirim izni ister; verilmediyse `false` döner.
  Future<bool> requestPermission();
}
