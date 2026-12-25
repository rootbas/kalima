import 'dart:async';

import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class FakeLocationSource implements LocationSource {
  FakeLocationSource({
    this.kind = LocationSourceKind.demo,
    this.continuesInBackground = false,
    this.ensureReadyError,
    List<TrackPoint>? points,
  }) : _points =
           points ??
           [
             TrackPoint(
               latitude: 55.751244,
               longitude: 37.618423,
               recordedAt: DateTime(2026),
             ),
           ];

  @override
  final LocationSourceKind kind;

  @override
  final bool continuesInBackground;

  final Object? ensureReadyError;
  final List<TrackPoint> _points;
  final _controller = StreamController<TrackPoint>.broadcast(sync: true);

  @override
  Future<void> ensureReady() async {
    if (ensureReadyError != null) {
      throw ensureReadyError!;
    }
  }

  @override
  Stream<TrackPoint> watchPositions() {
    scheduleMicrotask(() {
      for (final point in _points) {
        if (!_controller.isClosed) {
          _controller.add(point);
        }
      }
    });
    return _controller.stream;
  }

  void emit(TrackPoint point) {
    _controller.add(point);
  }

  Future<void> dispose() => _controller.close();
}
