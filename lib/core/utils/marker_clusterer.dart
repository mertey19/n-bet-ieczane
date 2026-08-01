/// Harita işaretçileri için hafif, bağımsız ızgara tabanlı kümeleme.
///
/// Yakınlaştırma düzeyine göre dünya, hücrelere bölünür; aynı hücreye düşen
/// noktalar tek küme olarak temsil edilir. Harita paketinden bağımsızdır ve
/// birim testiyle doğrulanır.
library;

/// Kümelenecek tek nokta.
class ClusterPoint<T> {
  const ClusterPoint({
    required this.latitude,
    required this.longitude,
    required this.data,
  });

  final double latitude;
  final double longitude;
  final T data;
}

/// Kümeleme sonucu: tek eleman veya centroid'i ile bir grup.
class MarkerCluster<T> {
  const MarkerCluster({
    required this.latitude,
    required this.longitude,
    required this.items,
  });

  final double latitude;
  final double longitude;
  final List<T> items;

  bool get isCluster => items.length > 1;
}

/// Noktaları verilen yakınlaştırma düzeyine göre kümeler.
///
/// [zoom] büyüdükçe hücreler küçülür ve kümeler çözülür. [minZoomToExpand]
/// üzerindeki yakınlaştırmalarda kümeleme yapılmaz.
List<MarkerCluster<T>> clusterByGrid<T>({
  required List<ClusterPoint<T>> points,
  required double zoom,
  double minZoomToExpand = 15,
}) {
  if (points.isEmpty) return const [];
  if (zoom >= minZoomToExpand) {
    // Kümeler çözülür; ancak AYNI koordinattaki kayıtlar üst üste binmesin
    // diye tek küme işaretçisi olarak kalır.
    final byCoordinate = <String, List<ClusterPoint<T>>>{};
    for (final point in points) {
      byCoordinate
          .putIfAbsent('${point.latitude}:${point.longitude}', () => [])
          .add(point);
    }
    return [
      for (final group in byCoordinate.values)
        MarkerCluster(
          latitude: group.first.latitude,
          longitude: group.first.longitude,
          items: [for (final point in group) point.data],
        ),
    ];
  }

  // Hücre boyutu: zoom 10'da ~0.04 derece, her zoom adımında yarıya iner.
  final cellSize = 40 / (1 << zoom.clamp(0, 22).toInt());
  final buckets = <String, List<ClusterPoint<T>>>{};
  for (final point in points) {
    final row = (point.latitude / cellSize).floor();
    final column = (point.longitude / cellSize).floor();
    buckets.putIfAbsent('$row:$column', () => []).add(point);
  }

  return [
    for (final bucket in buckets.values)
      MarkerCluster(
        latitude:
            bucket.map((p) => p.latitude).reduce((a, b) => a + b) /
            bucket.length,
        longitude:
            bucket.map((p) => p.longitude).reduce((a, b) => a + b) /
            bucket.length,
        items: [for (final point in bucket) point.data],
      ),
  ];
}
