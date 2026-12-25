import 'package:kalima/features/tracking/domain/entities/track_analysis.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

class TrackDetailsState {
  const TrackDetailsState({
    this.points = const [],
    this.previewPoints = const [],
    this.stats,
    this.gpx,
    this.isLoading = true,
    this.isAnalyzing = false,
    this.errorMessage,
  });

  final List<TrackPoint> points;
  final List<TrackPoint> previewPoints;
  final TrackStats? stats;
  final String? gpx;
  final bool isLoading;
  final bool isAnalyzing;
  final String? errorMessage;

  TrackDetailsState copyWith({
    List<TrackPoint>? points,
    List<TrackPoint>? previewPoints,
    TrackStats? stats,
    String? gpx,
    bool? isLoading,
    bool? isAnalyzing,
    String? errorMessage,
  }) {
    return TrackDetailsState(
      points: points ?? this.points,
      previewPoints: previewPoints ?? this.previewPoints,
      stats: stats ?? this.stats,
      gpx: gpx ?? this.gpx,
      isLoading: isLoading ?? this.isLoading,
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      errorMessage: errorMessage,
    );
  }
}
