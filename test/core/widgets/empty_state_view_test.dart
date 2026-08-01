import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/widgets/empty_state_view.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('başlık, mesaj ve aksiyon gösterilir; aksiyon tetiklenir', (
    tester,
  ) async {
    var tapped = false;
    await pumpLocalized(
      tester,
      Scaffold(
        body: EmptyStateView(
          icon: Icons.local_pharmacy_outlined,
          title: 'Nöbetçi eczane bulunamadı',
          message: 'Farklı bir bölge deneyin.',
          actionLabel: 'Bölgeyi değiştir',
          onAction: () => tapped = true,
        ),
      ),
    );

    expect(find.text('Nöbetçi eczane bulunamadı'), findsOneWidget);
    expect(find.text('Farklı bir bölge deneyin.'), findsOneWidget);

    await tester.tap(find.text('Bölgeyi değiştir'));
    expect(tapped, isTrue);
  });

  testWidgets('aksiyon verilmezse buton gösterilmez', (tester) async {
    await pumpLocalized(
      tester,
      const Scaffold(
        body: EmptyStateView(icon: Icons.favorite_border_rounded, title: 'Boş'),
      ),
    );
    expect(find.byType(FilledButton), findsNothing);
  });
}
