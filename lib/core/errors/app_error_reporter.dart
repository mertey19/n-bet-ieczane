import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sağlayıcıdan bağımsız hata raporlama arayüzü.
///
/// Crashlytics/Sentry gibi bir servis entegre edildiğinde bu arayüzü
/// uygulayan bir adapter yazılır ve [appErrorReporter] değiştirilir;
/// uygulama kodu etkilenmez.
///
/// GİZLİLİK: context içine kullanıcının kesin konumu, telefon numarası,
/// API anahtarı veya Supabase anahtarları gibi hassas veriler KONMAZ.
abstract interface class AppErrorReporter {
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  });
}

/// Geliştirme derlemesinde hataları konsola yazan raporlayıcı.
class DebugErrorReporter implements AppErrorReporter {
  const DebugErrorReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  }) async {
    debugPrint('[HATA] $error');
    if (context.isNotEmpty) debugPrint('[HATA-BAGLAM] $context');
    debugPrintStack(stackTrace: stackTrace, maxFrames: 12);
  }
}

/// Üretimde harici servis yapılandırılmadığında kullanılan pasif raporlayıcı.
/// Hatalar yutulmaz; Flutter'ın kendi hata kanalı çalışmaya devam eder,
/// yalnızca harici raporlama yapılmaz.
class NoopErrorReporter implements AppErrorReporter {
  const NoopErrorReporter();

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> context = const {},
  }) async {}
}

/// Etkin raporlayıcı. Bootstrap ve Riverpod observer bu global üzerinden
/// erişir; testler veya gelecekteki Crashlytics/Sentry adaptörü bunu
/// değiştirebilir.
AppErrorReporter appErrorReporter = kDebugMode
    ? const DebugErrorReporter()
    : const NoopErrorReporter();

final errorReporterProvider = Provider<AppErrorReporter>((ref) {
  return appErrorReporter;
});

/// Riverpod provider hatalarını merkezi raporlayıcıya iletir; hata yutulmaz,
/// yalnızca kaydedilir (provider hatası zaten state üzerinden yayılır).
class ReportingProviderObserver extends ProviderObserver {
  const ReportingProviderObserver();

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    appErrorReporter.recordError(
      error,
      stackTrace,
      context: {'provider': provider.name ?? provider.runtimeType.toString()},
    );
  }
}
