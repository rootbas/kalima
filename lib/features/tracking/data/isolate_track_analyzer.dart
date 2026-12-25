import 'package:flutter/foundation.dart';
import 'package:kalima/features/tracking/domain/entities/track_analysis.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/track_analysis.dart';
import 'package:kalima/features/tracking/domain/track_analyzer.dart';

class IsolateTrackAnalyzer implements TrackAnalyzer {
  const IsolateTrackAnalyzer();

  @override
  Future<TrackAnalysis> analyze(List<TrackPoint> points) {
    if (points.length < isolatePointThreshold) {
      return Future.value(analyzeTrack(points));
    }
    return compute(analyzeTrack, points);
  }
}
