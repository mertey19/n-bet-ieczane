import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/features/reports/domain/entities/pharmacy_report.dart';
import 'package:nobetci_eczanem/features/reports/domain/report_repository.dart';
import 'package:nobetci_eczanem/features/reports/presentation/providers/report_providers.dart';
import 'package:nobetci_eczanem/features/reports/presentation/screens/report_screen.dart';

import '../../helpers/pump_app.dart';

class _RateLimitedRepository implements ReportRepository {
  @override
  Future<void> submit(PharmacyReport report) async {
    throw const RateLimitedException();
  }
}

class _ServerErrorRepository implements ReportRepository {
  @override
  Future<void> submit(PharmacyReport report) async {
    throw const ServerException(statusCode: 500);
  }
}

void main() {
  testWidgets('sunucu 429 döndürünce kullanıcı dostu mesaj gösterilir', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      const ReportScreen(pharmacyId: 'p-rl'),
      overrides: [
        reportRepositoryProvider.overrideWithValue(_RateLimitedRepository()),
      ],
    );

    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Raporu gönder'));
    await tester.pumpAndSettle();

    expect(find.textContaining('çok fazla istek gönderildi'), findsOneWidget);
    // Teknik gövde/durum kodu son kullanıcıya gösterilmez.
    expect(find.textContaining('429'), findsNothing);
  });

  testWidgets('sunucu hatasında taslak korunur ve genel mesaj gösterilir', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      const ReportScreen(pharmacyId: 'p-err'),
      overrides: [
        reportRepositoryProvider.overrideWithValue(_ServerErrorRepository()),
      ],
    );

    await tester.enterText(find.byType(TextField), 'taslak açıklama metni');
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Raporu gönder'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Raporu gönder'));
    await tester.tap(find.text('Raporu gönder'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.textContaining('Sunucuda bir sorun'), findsOneWidget);
    // Taslak korunur; ekran kapanmaz. Teknik durum kodu gösterilmez
    // (karakter sayacındaki "/500" hariç ayrı bir '500' metni yoktur).
    expect(find.text('taslak açıklama metni'), findsOneWidget);
    expect(find.textContaining('statusCode'), findsNothing);
    expect(find.textContaining('ServerException'), findsNothing);
  });
}
