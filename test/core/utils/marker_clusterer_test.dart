import 'package:flutter_test/flutter_test.dart';
import 'package:nobetci_eczanem/core/utils/marker_clusterer.dart';

void main() {
  const closePoints = [
    ClusterPoint(latitude: 39.9330, longitude: 32.8590, data: 'a'),
    ClusterPoint(latitude: 39.9334, longitude: 32.8597, data: 'b'),
    ClusterPoint(latitude: 39.9338, longitude: 32.8601, data: 'c'),
  ];

  test('boş liste boş sonuç döner', () {
    expect(clusterByGrid<String>(points: const [], zoom: 10), isEmpty);
  });

  test('düşük zoomda yakın noktalar tek kümede toplanır', () {
    final clusters = clusterByGrid(points: closePoints, zoom: 8);
    expect(clusters.length, 1);
    expect(clusters.single.isCluster, isTrue);
    expect(clusters.single.items, hasLength(3));
  });

  test('küme merkezi noktaların ortalamasıdır', () {
    final cluster = clusterByGrid(points: closePoints, zoom: 8).single;
    expect(cluster.latitude, closeTo(39.9334, 0.001));
    expect(cluster.longitude, closeTo(32.8596, 0.001));
  });

  test('yüksek zoomda kümeler çözülür', () {
    final clusters = clusterByGrid(points: closePoints, zoom: 16);
    expect(clusters.length, 3);
    expect(clusters.every((cluster) => !cluster.isCluster), isTrue);
  });

  test('uzak noktalar aynı kümeye girmez', () {
    const points = [
      ClusterPoint(latitude: 39.93, longitude: 32.86, data: 'ankara'),
      ClusterPoint(latitude: 41.00, longitude: 28.98, data: 'istanbul'),
    ];
    final clusters = clusterByGrid(points: points, zoom: 10);
    expect(clusters.length, 2);
  });
}
