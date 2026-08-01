import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../core/config/config_validator.dart';
import '../core/config/env.dart';
import '../core/errors/app_error_reporter.dart';
import '../core/services/preferences.dart';
import 'app.dart';
import 'config_error_app.dart';

/// Uygulama başlangıcı: platform servisleri hazırlanır ve kök widget çalıştırılır.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Paketlenen Inter fontunun SIL OFL lisansı, uygulamanın lisanslar
  // ekranında (AboutDialog / LicensePage) görünür olmalıdır.
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Inter (font)'], license);
  });

  // Merkezi hata yakalama: hatalar sessizce yutulmaz; Flutter'ın normal
  // hata sunumu korunur, ek olarak raporlayıcıya iletilir.
  final defaultOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    appErrorReporter.recordError(
      details.exception,
      details.stack ?? StackTrace.empty,
      context: {'library': details.library},
    );
    defaultOnError?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    appErrorReporter.recordError(error, stackTrace);
    // Debug'da hatayı olağan akışa bırak (konsolda görünür); release'te
    // uygulamanın çökmesini engelle.
    return !kDebugMode;
  };

  // Türkçe tarih biçimlendirme verisini yükle.
  await initializeDateFormatting('tr');

  // Production yapılandırma denetimi: eksik/yanlış yapılandırmada uygulama
  // sessizce demo veriye düşmek yerine açık hata ekranı gösterir.
  final configErrors = validateProductionConfig(
    environment: AppConfig.environment,
    requestedSource: Env.dataSource,
    supabaseUrl: Env.supabaseUrl,
    supabaseAnonKey: Env.supabaseAnonKey,
    remoteApiBaseUrl: Env.remoteApiBaseUrl,
    izmirOpenApiUrl: Env.izmirOpenApiUrl,
    allowDemoData: Env.allowDemoData,
  );
  if (configErrors.isNotEmpty) {
    runApp(ConfigErrorApp(errors: configErrors));
    return;
  }

  final prefs = await SharedPreferences.getInstance();

  // Supabase yalnızca yapılandırılmışsa başlatılır; aksi halde uygulama
  // mock veri kaynağıyla tamamen çevrimdışı çalışabilir.
  if (AppConfig.supabaseConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
  }

  runApp(
    ProviderScope(
      observers: const [ReportingProviderObserver()],
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const NobetciEczanemApp(),
    ),
  );
}
