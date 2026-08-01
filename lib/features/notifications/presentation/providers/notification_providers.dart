import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/preferences.dart';
import '../../data/noop_notification_service.dart';
import '../../domain/notification_service.dart';
import '../../domain/notification_settings.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return const NoopNotificationService();
});

const String _settingsKey = 'notifications.settings';

/// Kalıcı bildirim tercihleri.
class NotificationSettingsController extends Notifier<NotificationSettings> {
  @override
  NotificationSettings build() {
    final raw = ref.read(sharedPreferencesProvider).getString(_settingsKey);
    if (raw == null) return const NotificationSettings();
    try {
      return NotificationSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object {
      return const NotificationSettings();
    }
  }

  Future<void> update(NotificationSettings settings) async {
    state = settings;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsController, NotificationSettings>(
      NotificationSettingsController.new,
    );
