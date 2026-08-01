import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/reports/presentation/screens/report_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('açıklama gerektiren türde boş gönderim engellenir', (
    tester,
  ) async {
    await pumpLocalized(tester, const ReportScreen(pharmacyId: 'p1'));

    // "Diğer" türünü seç ve boş açıklamayla göndermeyi dene.
    await tester.tap(find.text('Diğer'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Raporu gönder'));
    await tester.pump();

    expect(
      find.text('Bu bildirim türü için açıklama zorunludur.'),
      findsOneWidget,
    );

    // Taslak korunur: açıklama yazıp tekrar denendiğinde hata kaybolur.
    await tester.enterText(
      find.byType(TextField),
      'Bu kayıt mükerrer görünüyor',
    );
    await tester.pump();
    await tester.tap(find.text('Raporu gönder'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bu bildirim türü için açıklama zorunludur.'),
      findsNothing,
    );
  });

  testWidgets('yeni rapor türleri listelenir', (tester) async {
    await pumpLocalized(tester, const ReportScreen(pharmacyId: 'p1'));
    expect(find.text('Eczane bu bölgede değil'), findsOneWidget);
    expect(find.text('Mükerrer kayıt'), findsOneWidget);
  });

  testWidgets('kısa süre içinde ikinci rapor engellenir (cooldown)', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      const ReportScreen(pharmacyId: 'p1'),
      prefsValues: {'reports.lastSubmit.p1': DateTime.now().toIso8601String()},
    );

    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Raporu gönder'));
    await tester.pump();

    expect(
      find.textContaining('kısa süre önce bir bildirim gönderdiniz'),
      findsOneWidget,
    );
  });

  testWidgets('başarılı gönderim sonrası zaman damgası kaydedilir', (
    tester,
  ) async {
    await pumpLocalized(tester, const ReportScreen(pharmacyId: 'p2'));

    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Raporu gönder'));
    await tester.pumpAndSettle();

    expect(find.text('Teşekkürler, bildiriminiz alındı.'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('reports.lastSubmit.p2'), isNotNull);
  });
}
