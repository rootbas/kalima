import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:latlong2/latlong.dart';

class TrackMap extends StatefulWidget {
  const TrackMap({required this.points, super.key});

  static bool loadNetworkTiles = true;

  static const _moscow = LatLng(55.751244, 37.618423);
  static const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _userAgent = 'kalima.traillog';

  final List<TrackPoint> points;

  @override
  State<TrackMap> createState() => _TrackMapState();
}

class _TrackMapState extends State<TrackMap> {
  final _controller = MapController();
  var _didFitTrack = false;
  var _mapReady = false;

  @override
  void initState() {
    super.initState();
    _didFitTrack = widget.points.isNotEmpty;
  }

  @override
  void didUpdateWidget(TrackMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.points.isEmpty) {
      if (oldWidget.points.isNotEmpty) {
        _didFitTrack = false;
        _moveTo(_centerFor(const []), 13);
      }
      return;
    }
    if (!_didFitTrack) {
      _fitTrack();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final latLngs = [
      for (final point in widget.points) LatLng(point.latitude, point.longitude),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: _centerFor(widget.points),
          initialZoom: widget.points.isEmpty ? 13 : 16,
          initialRotation: 0,
          initialCameraFit: latLngs.length >= 2
              ? CameraFit.coordinates(
                  coordinates: latLngs,
                  padding: const EdgeInsets.all(32),
                  maxZoom: 17,
                )
              : null,
          minZoom: 3,
          maxZoom: 19,
          backgroundColor: colors.surfaceContainerHighest,
          backgroundGridOptions: null,
          interactionOptions: InteractionOptions(
            flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            cursorKeyboardRotationOptions:
                CursorKeyboardRotationOptions.disabled(),
          ),
          onMapReady: () {
            _mapReady = true;
            if (!_didFitTrack && widget.points.isNotEmpty) {
              _fitTrack();
            }
          },
        ),
        children: [
          if (TrackMap.loadNetworkTiles)
            TileLayer(
              urlTemplate: TrackMap._tileUrl,
              userAgentPackageName: TrackMap._userAgent,
            ),
          if (latLngs.length >= 2)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: latLngs,
                  color: colors.primary,
                  strokeWidth: 5,
                ),
              ],
            ),
          if (latLngs.isNotEmpty)
            MarkerLayer(
              markers: [
                Marker(
                  point: latLngs.last,
                  width: 18,
                  height: 18,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.onPrimary, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          if (TrackMap.loadNetworkTiles)
            SimpleAttributionLayer.singleLink(
              text: '© OpenStreetMap contributors',
            ),
        ],
      ),
    );
  }

  void _fitTrack() {
    if (widget.points.isEmpty) {
      return;
    }
    _didFitTrack = true;
    final latLngs = [
      for (final point in widget.points) LatLng(point.latitude, point.longitude),
    ];
    if (latLngs.length == 1) {
      _moveTo(latLngs.first, 16);
      return;
    }
    _runWhenReady(() {
      _controller.fitCamera(
        CameraFit.coordinates(
          coordinates: latLngs,
          padding: const EdgeInsets.all(32),
          maxZoom: 17,
        ),
      );
    });
  }

  void _moveTo(LatLng center, double zoom) {
    _runWhenReady(() => _controller.move(center, zoom));
  }

  void _runWhenReady(VoidCallback action) {
    if (_mapReady) {
      action();
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _mapReady) {
        action();
      }
    });
  }

  static LatLng _centerFor(List<TrackPoint> points) {
    if (points.isEmpty) {
      return TrackMap._moscow;
    }
    final last = points.last;
    return LatLng(last.latitude, last.longitude);
  }
}
