import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../pharmacies/data/models/pharmacy_duty_model.dart';

/// Favori eczaneleri cihazda saklar; internet olmadan da erişilebilir.
///
/// Depolama biçimi sürümlüdür:
/// * v1: çıplak model listesi (`favorites.v1` anahtarı)
/// * v2: `{"version": 2, "items": [...]}` zarfı (`favorites.v2` anahtarı)
/// v1 verisi ilk okumada v2'ye taşınır; bozuk tek bir kayıt diğer favorileri
/// düşürmez, yalnızca o kayıt atlanır.
///
/// Anahtarlar [AppConfig.storageScope] ile ortama göre ayrılır: staging
/// favorileri production favorileriyle aynı anahtarı paylaşmaz.
class FavoritesLocalDataSource {
  const FavoritesLocalDataSource(this._prefs, {String? storageScope})
    : _scope = storageScope ?? AppConfig.storageScope;

  final SharedPreferences _prefs;
  final String _scope;

  static const int storageVersion = 2;

  String get _key => '${_scope}favorites.v2';
  String get _legacyV1Key => '${_scope}favorites.v1';

  List<PharmacyDutyModel> readAll() {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      return _decodeItems(raw, enveloped: true);
    }
    // Geriye dönük migration: v1 -> v2
    final legacy = _prefs.getString(_legacyV1Key);
    if (legacy == null) return const [];
    final migrated = _decodeItems(legacy, enveloped: false);
    // Senkron okuma yolunda beklemeye gerek yok; yazımlar sıraya girer.
    writeAll(migrated);
    _prefs.remove(_legacyV1Key);
    return migrated;
  }

  List<PharmacyDutyModel> _decodeItems(String raw, {required bool enveloped}) {
    try {
      final decoded = jsonDecode(raw);
      final List<dynamic> list;
      if (enveloped) {
        if (decoded is! Map<String, dynamic>) return const [];
        list = decoded['items'] as List<dynamic>? ?? const [];
      } else {
        if (decoded is! List) return const [];
        list = decoded;
      }
      final models = <PharmacyDutyModel>[];
      for (final item in list) {
        try {
          models.add(PharmacyDutyModel.fromJson(item as Map<String, dynamic>));
        } on Object {
          // Bozuk favori kaydı uygulamayı çökertmez; kayıt atlanır.
          continue;
        }
      }
      return models;
    } on Object {
      return const [];
    }
  }

  Future<void> writeAll(List<PharmacyDutyModel> models) async {
    await _prefs.setString(
      _key,
      jsonEncode({
        'version': storageVersion,
        'items': [for (final model in models) model.toJson()],
      }),
    );
  }
}
