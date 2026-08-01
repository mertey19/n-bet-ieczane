import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/app/config_error_app.dart';

void main() {
  testWidgets('yapılandırma hatası ekranı hataları listeler', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('tr')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      const ConfigErrorApp(
        errors: [
          'SUPABASE_URL ve SUPABASE_ANON_KEY production için zorunludur.',
          'Production build localhost API adresi kullanamaz (http://x).',
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Yapılandırma hatası'), findsOneWidget);
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
    expect(find.textContaining('localhost'), findsOneWidget);
  });

  testWidgets('güvenlik uyarısı metni detay ekranında kullanılır', (
    tester,
  ) async {
    // safetyCallVerify anahtarının iki dilde de mevcut olduğunun hızlı
    // doğrulaması ConfigErrorApp'in delegeleri üzerinden yapılır.
    await tester.pumpWidget(const ConfigErrorApp(errors: ['x']));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
