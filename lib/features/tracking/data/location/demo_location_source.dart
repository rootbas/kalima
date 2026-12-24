import 'dart:async';
import 'dart:math' as math;

import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class DemoLocationSource implements LocationSource {
  @override
  LocationSourceKind get kind => LocationSourceKind.demo;

  @override
  bool get continuesInBackground => false;

  @override
  Future<void> ensureReady() async {}

  @override
  Stream<TrackPoint> watchPositions() async* {
    var index = 0;

    TrackPoint nextPoint() {
      final angle = index * 0.8;
      final point = TrackPoint(
        latitude: 55.751244 + index * 0.00008 + math.sin(angle) * 0.00015,
        longitude: 37.618423 + index * 0.00012 + math.cos(angle) * 0.00018,
        recordedAt: DateTime.now(),
      );
      index += 1;
      return point;
    }

    yield nextPoint();
    yield* Stream.periodic(const Duration(seconds: 1), (_) => nextPoint());
  }
}
