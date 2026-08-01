import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/widgets/freshness_label.dart';

import '../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 7, 30, 12);

  testWidgets('taze veri göreli zamanla gösterilir', (tester) async {
    await pumpLocalized(
      tester,
      Scaffold(
        body: FreshnessLabel(
          timestamp: now.subtract(const Duration(minutes: 12)),
          now: now,
        ),
      ),
    );
    expect(find.text('12 dakika önce güncellendi'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
  });

  testWidgets('eski veri uyarı ikonu ve metniyle gösterilir', (tester) async {
    await pumpLocalized(
      tester,
      Scaffold(
        body: FreshnessLabel(
          timestamp: now.subtract(const Duration(hours: 3)),
          now: now,
        ),
      ),
    );
    expect(find.textContaining('Bu bilgi eski olabilir'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('zaman bilinmiyorsa açıkça belirtilir', (tester) async {
    await pumpLocalized(
      tester,
      Scaffold(body: FreshnessLabel(timestamp: null, now: now)),
    );
    expect(find.text('Güncelleme zamanı bilinmiyor'), findsOneWidget);
  });
}
