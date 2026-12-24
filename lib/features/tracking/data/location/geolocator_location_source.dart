import 'package:geolocator/geolocator.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class LocationPermissionDeniedException implements Exception {
  const LocationPermissionDeniedException([
    this.message = 'Нет разрешения на геолокацию',
  ]);

  final String message;

  @override
  String toString() => message;
}

class LocationDisabledException implements Exception {
  const LocationDisabledException([
    this.message = 'Служба геолокации выключена',
  ]);

  final String message;

  @override
  String toString() => message;
}

class GeolocatorLocationSource implements LocationSource {
  @override
  LocationSourceKind get kind => LocationSourceKind.gps;

  @override
  bool get continuesInBackground => false;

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
  }

  @override
  Stream<TrackPoint> watchPositions() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    return Geolocator.getPositionStream(locationSettings: settings).map(
      (position) => TrackPoint(
        latitude: position.latitude,
        longitude: position.longitude,
        recordedAt: position.timestamp,
      ),
    );
  }
}
