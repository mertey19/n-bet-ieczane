import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../pharmacies/data/models/pharmacy_mapper.dart';
import '../../pharmacies/domain/entities/pharmacy.dart';
import '../domain/favorites_repository.dart';
import 'favorites_local_data_source.dart';

/// Favoriler öncelikle cihazda tutulur; kullanıcı Supabase oturumu açmışsa
/// arka planda `user_favorites` tablosuyla senkronize edilir. Senkronizasyon
/// hatası kullanıcı deneyimini bozmaz, yerel kayıt her zaman geçerlidir.
class FavoritesRepositoryImpl implements FavoritesRepository {
  FavoritesRepositoryImpl({required this._local, this._remote});

  final FavoritesLocalDataSource _local;
  final SupabaseClient? _remote;

  @override
  List<Pharmacy> getAll() => [
    for (final model in _local.readAll()) model.toEntity(),
  ];

  @override
  Future<void> save(Pharmacy pharmacy) async {
    final models = _local.readAll();
    final updated = [
      for (final model in models)
        if (model.id != pharmacy.id) model,
      pharmacy.toModel(),
    ];
    await _local.writeAll(updated);
    await _syncAdd(pharmacy.id);
  }

  @override
  Future<void> remove(String pharmacyId) async {
    final models = _local.readAll();
    await _local.writeAll([
      for (final model in models)
        if (model.id != pharmacyId) model,
    ]);
    await _syncRemove(pharmacyId);
  }

  String? get _userId => _remote?.auth.currentSession?.user.id;

  Future<void> _syncAdd(String pharmacyId) async {
    final userId = _userId;
    if (_remote == null || userId == null) return;
    try {
      await _remote.from('user_favorites').upsert({
        'user_id': userId,
        'pharmacy_id': pharmacyId,
      }, onConflict: 'user_id,pharmacy_id');
    } on Object catch (error) {
      debugPrint('Favori senkronizasyonu ertelendi: $error');
    }
  }

  Future<void> _syncRemove(String pharmacyId) async {
    final userId = _userId;
    if (_remote == null || userId == null) return;
    try {
      await _remote.from('user_favorites').delete().match({
        'user_id': userId,
        'pharmacy_id': pharmacyId,
      });
    } on Object catch (error) {
      debugPrint('Favori silme senkronizasyonu ertelendi: $error');
    }
  }
}
