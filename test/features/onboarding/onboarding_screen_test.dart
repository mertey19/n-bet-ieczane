import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/features/onboarding/presentation/screens/onboarding_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('konum izni gerekçesini ve iki seçeneği gösterir', (
    tester,
  ) async {
    await pumpLocalized(tester, const OnboardingScreen());

    expect(find.text('Nöbetçi Eczanem'), findsOneWidget);
    expect(find.text('Size en yakın nöbetçi eczaneyi bulalım'), findsOneWidget);
    // Kullanıcı izin vermeden de devam edebilmeli: iki yol da sunulur.
    expect(find.text('Konumumla devam et'), findsOneWidget);
    expect(find.text('Şehir seçerek devam et'), findsOneWidget);
    // Gizlilik notu görünür olmalı.
    expect(find.textContaining('izniniz olmadan'), findsOneWidget);
  });
}
