import 'package:kalima/features/tracking/domain/entities/track_analysis.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

abstract interface class TrackAnalyzer {
  Future<TrackAnalysis> analyze(List<TrackPoint> points);
}
