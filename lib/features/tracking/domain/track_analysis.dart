import 'dart:math' as math;

import 'package:kalima/features/tracking/domain/entities/track_analysis.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

const previewPointLimit = 400;
const isolatePointThreshold = 32;

TrackAnalysis analyzeTrack(List<TrackPoint> points) {
  return TrackAnalysis(
    stats: TrackStats(
      distanceMeters: trackDistanceMeters(points),
      pointCount: points.length,
    ),
    previewPoints: downsampleTrack(points),
    gpx: encodeGpx(points),
  );
}

double trackDistanceMeters(List<TrackPoint> points) {
  if (points.length < 2) {
    return 0;
  }

  var distance = 0.0;
  for (var i = 1; i < points.length; i++) {
    distance += _haversineMeters(points[i - 1], points[i]);
  }
  return distance;
}

List<TrackPoint> downsampleTrack(
  List<TrackPoint> points, {
  int maxPoints = previewPointLimit,
}) {
  if (points.length <= maxPoints) {
    return List<TrackPoint>.of(points, growable: false);
  }

  final result = <TrackPoint>[points.first];
  final inner = maxPoints - 2;
  final span = points.length - 2;
  var lastIndex = 0;

  for (var i = 0; i < inner; i++) {
    final index = 1 + ((i * span) / inner).floor();
    if (index != lastIndex && index < points.length - 1) {
      result.add(points[index]);
      lastIndex = index;
    }
  }

  result.add(points.last);
  return result;
}

String encodeGpx(List<TrackPoint> points, {String name = 'TrailLog'}) {
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<gpx version="1.1" creator="TrailLog">')
    ..writeln('  <trk>')
    ..writeln('    <name>$name</name>')
    ..writeln('    <trkseg>');

  for (final point in points) {
    buffer
      ..writeln(
        '      <trkpt lat="${point.latitude}" lon="${point.longitude}">',
      )
      ..writeln(
        '        <time>${point.recordedAt.toUtc().toIso8601String()}</time>',
      )
      ..writeln('      </trkpt>');
  }

  buffer
    ..writeln('    </trkseg>')
    ..writeln('  </trk>')
    ..writeln('</gpx>');
  return buffer.toString();
}

double _haversineMeters(TrackPoint a, TrackPoint b) {
  const earthRadius = 6371000.0;
  final lat1 = _toRadians(a.latitude);
  final lat2 = _toRadians(b.latitude);
  final dLat = _toRadians(b.latitude - a.latitude);
  final dLon = _toRadians(b.longitude - a.longitude);
  final h =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * earthRadius * math.asin(math.min(1, math.sqrt(h)));
}

double _toRadians(double degrees) => degrees * math.pi / 180;
