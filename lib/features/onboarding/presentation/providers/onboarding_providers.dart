import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/preferences.dart';

const String _onboardingKey = 'onboarding.completed';

/// İlk açılış tanıtım/izin ekranının tamamlanma durumu.
class OnboardingCompletedController extends Notifier<bool> {
  @override
  bool build() =>
      ref.read(sharedPreferencesProvider).getBool(_onboardingKey) ?? false;

  Future<void> complete() async {
    state = true;
    await ref.read(sharedPreferencesProvider).setBool(_onboardingKey, true);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedController, bool>(
      OnboardingCompletedController.new,
    );
