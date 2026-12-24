import 'package:kalima/features/tracking/domain/entities/track_point.dart';

enum LocationSourceKind { gps, demo }

abstract interface class LocationSource {
  LocationSourceKind get kind;

  bool get continuesInBackground;

  Future<void> ensureReady();

  Stream<TrackPoint> watchPositions();
}
