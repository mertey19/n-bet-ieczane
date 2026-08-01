import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/errors/app_exception.dart';
import 'package:nobetci_eczanem/core/widgets/app_error_view.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('ağ hatasında yerelleştirilmiş mesaj ve tekrar dene butonu', (
    tester,
  ) async {
    var retried = false;
    await pumpLocalized(
      tester,
      Scaffold(
        body: AppErrorView(
          error: const NetworkException('socket'),
          onRetry: () => retried = true,
        ),
      ),
    );

    // Teknik ayrıntı ('socket') asla görünmez; kullanıcı dostu mesaj görünür.
    expect(find.textContaining('İnternet bağlantısı yok'), findsOneWidget);
    expect(find.textContaining('socket'), findsNothing);

    await tester.tap(find.text('Tekrar dene'));
    expect(retried, isTrue);
  });

  testWidgets('çevrimdışı ve önbellek yok durumu açık mesajla gösterilir', (
    tester,
  ) async {
    await pumpLocalized(
      tester,
      Scaffold(
        body: AppErrorView(error: const CacheMissException(), onRetry: () {}),
      ),
    );
    expect(find.textContaining('kayıtlı veri bulunamadı'), findsOneWidget);
  });

  testWidgets('bilinmeyen hata genel mesaja düşer ve ek aksiyon gösterilir', (
    tester,
  ) async {
    var actionTapped = false;
    await pumpLocalized(
      tester,
      Scaffold(
        body: AppErrorView(
          error: StateError('iç detay'),
          onRetry: () {},
          actionLabel: 'Bölgeyi değiştir',
          onAction: () => actionTapped = true,
        ),
      ),
    );

    expect(find.textContaining('Beklenmeyen bir hata'), findsOneWidget);
    expect(find.textContaining('iç detay'), findsNothing);

    await tester.tap(find.text('Bölgeyi değiştir'));
    expect(actionTapped, isTrue);
  });
}
