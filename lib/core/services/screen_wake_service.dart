import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ekranın kapanmasını önleme soyutlaması.
///
/// Gece Acil Modu gibi ekranların açık kalması istenen durumlar için
/// altyapı sağlar. MVP'de gerçek bir wakelock paketi eklenmemiştir;
/// `wakelock_plus` benzeri bir paket entegre edildiğinde bu arayüz
/// uygulanır ve provider'daki implementasyon değiştirilir. Ekran kodu
/// yalnızca arayüzü bilir.
abstract interface class ScreenWakeService {
  Future<void> setKeepAwake(bool enabled);
}

/// Pasif implementasyon: hiçbir şey yapmaz.
class NoopScreenWakeService implements ScreenWakeService {
  const NoopScreenWakeService();

  @override
  Future<void> setKeepAwake(bool enabled) async {}
}

final screenWakeServiceProvider = Provider<ScreenWakeService>((ref) {
  return const NoopScreenWakeService();
});
