import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/marker_clusterer.dart';

/// Karo sağlayıcı fabrikası.
///
/// Üretimde OSM karolarını ağdan indirir; karo hataları (çevrimdışı, iptal
/// edilen bağlantı) uygulama hatasına dönüşmez. Disk önbelleği
/// [AppConfig.mapTileCacheMaxBytes] ile sınırlandırılır (sınırsız büyümez).
/// Testler bu provider'ı ağa çıkmayan bir sahte sağlayıcıyla override eder.
final mapTileProviderFactoryProvider = Provider<TileProvider Function()>((ref) {
  return () => NetworkTileProvider(
    silenceExceptions: true,
    cachingProvider: BuiltInMapCachingProvider.getOrCreateInstance(
      maxCacheSize: AppConfig.mapTileCacheMaxBytes,
    ),
  );
});

/// Harita üzerinde gösterilecek tek işaretçi verisi (sağlayıcı bağımsız).
class MapMarkerData {
  const MapMarkerData({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.selected = false,
  });

  final String id;
  final double latitude;
  final double longitude;
  final bool selected;
}

/// Harita sağlayıcısından bağımsız ince kontrol arayüzü.
abstract class AppMapController {
  void move(double latitude, double longitude, {double? zoom});

  /// Mevcut kamera merkezini koruyarak yakınlaştırmayı [delta] kadar değiştirir.
  void zoomBy(double delta);
}

/// Eczane haritası; sağlayıcı soyutlamasının giriş noktası.
///
/// [AppConfig.mapProvider] `googleMaps` seçilse bile Google katmanı
/// eklenene kadar OpenStreetMap (flutter_map) ile çizilir; ekranlar yalnızca
/// bu widget'ı ve [AppMapController] arayüzünü bilir, bu sayede sağlayıcı
/// değişimi ekran kodunu etkilemez.
class PharmacyMapView extends ConsumerStatefulWidget {
  const PharmacyMapView({
    super.key,
    required this.initialLatitude,
    required this.initialLongitude,
    this.initialZoom = 13,
    required this.markers,
    this.userLatitude,
    this.userLongitude,
    required this.onMarkerTap,
    this.onMapTap,
    this.onControllerReady,
    this.onZoomChanged,
  });

  final double initialLatitude;
  final double initialLongitude;
  final double initialZoom;
  final List<MapMarkerData> markers;
  final double? userLatitude;
  final double? userLongitude;
  final ValueChanged<String> onMarkerTap;
  final VoidCallback? onMapTap;
  final ValueChanged<AppMapController>? onControllerReady;
  final ValueChanged<double>? onZoomChanged;

  @override
  ConsumerState<PharmacyMapView> createState() => _PharmacyMapViewState();
}

class _FlutterMapControllerAdapter implements AppMapController {
  _FlutterMapControllerAdapter(this._controller, this._currentZoom);

  final MapController _controller;
  final double Function() _currentZoom;

  @override
  void move(double latitude, double longitude, {double? zoom}) {
    _controller.move(LatLng(latitude, longitude), zoom ?? _currentZoom());
  }

  @override
  void zoomBy(double delta) {
    final camera = _controller.camera;
    _controller.move(
      camera.center,
      (camera.zoom + delta).clamp(4, 18).toDouble(),
    );
  }
}

class _PharmacyMapViewState extends ConsumerState<PharmacyMapView> {
  final MapController _mapController = MapController();
  late double _zoom = widget.initialZoom;

  /// Widget ömrü boyunca tek karo sağlayıcı örneği kullanılır; her
  /// rebuild'de yenisini yaratmak, süren indirmelerin iptaline yol açar.
  late final TileProvider _tileProvider = ref.read(
    mapTileProviderFactoryProvider,
  )();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onControllerReady?.call(
        _FlutterMapControllerAdapter(_mapController, () => _zoom),
      );
    });
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sağlayıcı seçimi: Google katmanı henüz eklenmediği için her iki
    // durumda da OSM çizilir (bkz. sınıf dokümantasyonu).
    return _buildOsmMap(context);
  }

  Widget _buildOsmMap(BuildContext context) {
    final theme = Theme.of(context);
    final clusters = clusterByGrid(
      points: [
        for (final marker in widget.markers)
          ClusterPoint(
            latitude: marker.latitude,
            longitude: marker.longitude,
            data: marker,
          ),
      ],
      zoom: _zoom,
    );

    final markers = <Marker>[
      if (widget.userLatitude != null && widget.userLongitude != null)
        Marker(
          point: LatLng(widget.userLatitude!, widget.userLongitude!),
          width: 22,
          height: 22,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
      for (final cluster in clusters)
        if (cluster.isCluster)
          Marker(
            point: LatLng(cluster.latitude, cluster.longitude),
            width: 44,
            height: 44,
            child: _ClusterMarker(
              count: cluster.items.length,
              onTap: () => _mapController.move(
                LatLng(cluster.latitude, cluster.longitude),
                _zoom + 2,
              ),
            ),
          )
        else
          Marker(
            point: LatLng(cluster.latitude, cluster.longitude),
            width: cluster.items.first.selected ? 52 : 40,
            height: cluster.items.first.selected ? 52 : 40,
            child: _PharmacyMarker(
              selected: cluster.items.first.selected,
              onTap: () => widget.onMarkerTap(cluster.items.first.id),
            ),
          ),
    ];

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(widget.initialLatitude, widget.initialLongitude),
        initialZoom: widget.initialZoom,
        minZoom: 4,
        maxZoom: 18,
        onTap: (_, _) => widget.onMapTap?.call(),
        onMapEvent: (event) {
          final newZoom = event.camera.zoom;
          if (newZoom != _zoom) {
            setState(() => _zoom = newZoom);
            widget.onZoomChanged?.call(newZoom);
          }
        },
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          // MAP_TILE_URL tanımlıysa lisanslı sağlayıcı, değilse varsayılan OSM.
          urlTemplate: AppConfig.mapTileUrl,
          // OSM Tile Usage Policy: uygulamayı tanımlayan kararlı User-Agent.
          userAgentPackageName: AppConfig.mapUserAgentPackage,
          tileProvider: _tileProvider,
        ),
        MarkerLayer(markers: markers),
        // Widget "©" önekini kendisi basar; kaynak metni © içermez.
        // Atıf tıklanabilir: OSM telif sayfası dış tarayıcıda açılır.
        SimpleAttributionWidget(
          source: const Text('OpenStreetMap contributors'),
          onTap: () => launchUrl(
            Uri.parse(AppConfig.osmCopyrightUrl),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }
}

class _PharmacyMarker extends StatelessWidget {
  const _PharmacyMarker({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? scheme.tertiary : scheme.primary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black38)],
        ),
        child: Icon(
          Icons.local_pharmacy_rounded,
          size: selected ? 28 : 22,
          color: selected ? scheme.onTertiary : scheme.onPrimary,
        ),
      ),
    );
  }
}

class _ClusterMarker extends StatelessWidget {
  const _ClusterMarker({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          shape: BoxShape.circle,
          border: Border.all(color: scheme.secondary, width: 2),
        ),
        child: Center(
          child: Text(
            '$count',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
