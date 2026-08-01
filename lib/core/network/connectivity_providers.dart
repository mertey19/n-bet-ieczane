import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Platform bağlantı servisine erişim. Testlerde override edilebilir.
final connectivityProvider = Provider<Connectivity>((ref) => Connectivity());

/// Cihazın çevrimiçi olup olmadığını yayınlar.
final isOnlineStreamProvider = StreamProvider<bool>((ref) async* {
  final connectivity = ref.watch(connectivityProvider);
  bool hasConnection(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);

  yield hasConnection(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(hasConnection);
});

/// Senkron okunabilir bağlantı durumu. Durum bilinmiyorsa iyimser davranır;
/// gerçek ağ hataları zaten veri katmanında yakalanır.
final isOnlineProvider = Provider<bool>((ref) {
  return ref.watch(isOnlineStreamProvider).valueOrNull ?? true;
});
