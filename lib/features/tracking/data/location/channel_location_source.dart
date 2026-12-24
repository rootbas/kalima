import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class ChannelLocationSource implements LocationSource {
  ChannelLocationSource({MethodChannel? methods, EventChannel? events})
    : _methods = methods ?? const MethodChannel('kalima/tracking'),
      _events = events ?? const EventChannel('kalima/tracking_points');

  final MethodChannel _methods;
  final EventChannel _events;

  @override
  LocationSourceKind get kind => LocationSourceKind.gps;

  @override
  bool get continuesInBackground => true;

  @override
  Future<void> ensureReady() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationDisabledException();
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationPermissionDeniedException(
        'Разрешение на геолокацию отклонено',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationPermissionDeniedException(
        'Разрешение на геолокацию запрещено навсегда. '
        'Включите его в настройках приложения.',
      );
    }

    await _methods.invokeMethod<void>('ensureReady');
  }

  @override
  Stream<TrackPoint> watchPositions() async* {
    await _methods.invokeMethod<void>('start');

    final pending = await _methods.invokeListMethod<dynamic>(
      'drainPendingPoints',
    );
    for (final item in pending ?? const []) {
      yield _toPoint(item);
    }

    try {
      yield* _events.receiveBroadcastStream().map(_toPoint);
    } finally {
      await _methods.invokeMethod<void>('stop');
    }
  }

  TrackPoint _toPoint(dynamic item) {
    final map = Map<Object?, Object?>.from(item as Map);
    final recordedAtMs = map['recordedAt'];
    return TrackPoint(
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      recordedAt: recordedAtMs is num
          ? DateTime.fromMillisecondsSinceEpoch(recordedAtMs.toInt())
          : DateTime.now(),
    );
  }
}
