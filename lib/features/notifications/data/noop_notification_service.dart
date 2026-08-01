import '../domain/notification_service.dart';

/// MVP'de kullanılan pasif sağlayıcı: hiçbir bildirim göndermez.
///
/// Gerçek push sağlayıcısı (ör. Firebase Cloud Messaging) entegre
/// edildiğinde bu sınıf yerine o implementasyon bağlanır; arayüz
/// değişmediği için uygulama kodu etkilenmez.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  bool get isSupported => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => false;
}
