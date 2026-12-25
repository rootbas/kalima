import 'package:kalima/features/tracking/domain/entities/track_point.dart';

class TrackStats {
  const TrackStats({
    required this.distanceMeters,
    required this.pointCount,
  });

  final double distanceMeters;
  final int pointCount;
}

class TrackAnalysis {
  const TrackAnalysis({
    required this.stats,
    required this.previewPoints,
    required this.gpx,
  });

  final TrackStats stats;
  final List<TrackPoint> previewPoints;
  final String gpx;
}
