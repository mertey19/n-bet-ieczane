import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/config/app_config.dart';
import 'package:nobetci_eczanem/core/config/config_validator.dart';

List<String> validate({
  AppEnvironment environment = AppEnvironment.production,
  String requestedSource = 'supabase',
  String supabaseUrl = 'https://proje.supabase.co',
  String supabaseAnonKey = 'sb_publishable_ornek',
  String remoteApiBaseUrl = '',
  bool allowDemoData = false,
}) {
  return validateProductionConfig(
    environment: environment,
    requestedSource: requestedSource,
    supabaseUrl: supabaseUrl,
    supabaseAnonKey: supabaseAnonKey,
    remoteApiBaseUrl: remoteApiBaseUrl,
    allowDemoData: allowDemoData,
  );
}

void main() {
  test('development ortamında denetim uygulanmaz', () {
    expect(
      validate(
        environment: AppEnvironment.development,
        requestedSource: 'mock',
        supabaseUrl: '',
        supabaseAnonKey: '',
      ),
      isEmpty,
    );
  });

  test('geçerli production supabase yapılandırması temiz geçer', () {
    expect(validate(), isEmpty);
  });

  test('production mock, açık bayrak olmadan reddedilir', () {
    final errors = validate(requestedSource: 'mock');
    expect(errors, hasLength(1));
    expect(errors.single, contains('ALLOW_DEMO_DATA'));
  });

  test('production mock, ALLOW_DEMO_DATA=true ile açılabilir', () {
    expect(validate(requestedSource: 'mock', allowDemoData: true), isEmpty);
  });

  test(
    'production supabase eksik anahtarla açık hata verir (sessiz mock yok)',
    () {
      final errors = validate(supabaseUrl: '', supabaseAnonKey: '');
      expect(errors.single, contains('SUPABASE_URL'));
    },
  );

  test('production localhost supabase adresini reddeder', () {
    for (final host in ['localhost', '127.0.0.1', '10.0.2.2']) {
      final errors = validate(supabaseUrl: 'http://$host:54321');
      expect(errors.single, contains('localhost'), reason: 'host: $host');
    }
  });

  test('production remote: boş veya localhost URL reddedilir', () {
    expect(
      validate(requestedSource: 'remote', remoteApiBaseUrl: '').single,
      contains('REMOTE_API_BASE_URL'),
    );
    expect(
      validate(
        requestedSource: 'remote',
        remoteApiBaseUrl: 'http://127.0.0.1:9000',
      ).single,
      contains('localhost'),
    );
  });

  test('bilinmeyen kaynak adı production hatasıdır', () {
    expect(validate(requestedSource: 'scrape').single, contains('Bilinmeyen'));
  });

  test('staging ortamında da denetim uygulanmaz (yalnızca production)', () {
    expect(
      validate(environment: AppEnvironment.staging, requestedSource: 'mock'),
      isEmpty,
    );
  });
}
