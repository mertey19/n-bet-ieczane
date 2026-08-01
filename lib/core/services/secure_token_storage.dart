import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Hassas anahtarlar için güvenli depolama.
///
/// MVP'de zorunlu hesap girişi yoktur; bu servis, ileride eklenecek
/// Supabase Auth oturumu gibi hassas değerlerin SharedPreferences yerine
/// platformun güvenli deposunda tutulması için altyapı sağlar.
class SecureTokenStorage {
  const SecureTokenStorage([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const String _sessionKey = 'auth.session';

  Future<String?> readSession() => _storage.read(key: _sessionKey);

  Future<void> writeSession(String value) =>
      _storage.write(key: _sessionKey, value: value);

  Future<void> clearSession() => _storage.delete(key: _sessionKey);
}

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return const SecureTokenStorage();
});
