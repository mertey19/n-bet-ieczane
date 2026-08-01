import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import 'preferences.dart';

/// Önbellekten okunan bir kayıt ve kaydedilme zamanı.
class CacheEntry<T> {
  const CacheEntry({required this.data, required this.savedAt});

  final T data;
  final DateTime savedAt;

  Duration age({DateTime? now}) => (now ?? DateTime.now()).difference(savedAt);

  /// Kayıt, verilen tazelik süresini aştı mı?
  bool isStale(Duration ttl, {DateTime? now}) => age(now: now) > ttl;
}

/// SharedPreferences üzerinde zaman damgalı JSON önbelleği.
///
/// Son başarılı nöbet listesi gibi verileri cihazda saklar; internet
/// kesildiğinde eski veri, yaşıyla birlikte kullanıcıya sunulabilir.
///
/// Önbellek anahtarları [AppConfig.storageScope] ile ortama göre ayrılır;
/// staging test verisi production önbelleğine yazılmaz.
class LocalCacheService {
  const LocalCacheService(this._prefs, {String? storageScope})
    : _scope = storageScope ?? AppConfig.storageScope;

  final SharedPreferences _prefs;
  final String _scope;

  String get _prefix => '${_scope}cache.';
  static const String _savedAtKey = 'savedAt';
  static const String _dataKey = 'data';

  Future<void> writeJson(String key, Object data, {DateTime? now}) {
    final envelope = <String, Object>{
      _savedAtKey: (now ?? DateTime.now()).toIso8601String(),
      _dataKey: data,
    };
    return _prefs.setString('$_prefix$key', jsonEncode(envelope)).then((_) {});
  }

  /// [decode] ham JSON değerini tipe çevirir. Kayıt yoksa veya bozuksa
  /// `null` döner; bozuk kayıt sessizce temizlenir.
  CacheEntry<T>? readJson<T>(String key, T Function(Object raw) decode) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      final savedAt = DateTime.parse(envelope[_savedAtKey] as String);
      final data = decode(envelope[_dataKey] as Object);
      return CacheEntry(data: data, savedAt: savedAt);
    } on Object {
      _prefs.remove('$_prefix$key');
      return null;
    }
  }

  Future<void> remove(String key) => _prefs.remove('$_prefix$key').then((_) {});

  /// Tüm önbellek kayıtlarını siler (ayarlara dokunmaz).
  Future<void> clear() async {
    final cacheKeys = _prefs
        .getKeys()
        .where((key) => key.startsWith(_prefix))
        .toList();
    for (final key in cacheKeys) {
      await _prefs.remove(key);
    }
  }
}

final localCacheServiceProvider = Provider<LocalCacheService>((ref) {
  return LocalCacheService(ref.watch(sharedPreferencesProvider));
});
