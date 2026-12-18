import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class FakeLocationSource implements LocationSource {
  FakeLocationSource({
    this.kind = LocationSourceKind.demo,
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

  final Object? ensureReadyError;
  final List<TrackPoint> _points;

  @override
  Future<void> ensureReady() async {
    if (ensureReadyError != null) {
      throw ensureReadyError!;
    }
  }

  @override
  Stream<TrackPoint> watchPositions() {
    return Stream<TrackPoint>.fromIterable(_points);
  }

  Future<void> dispose() async {}
}
