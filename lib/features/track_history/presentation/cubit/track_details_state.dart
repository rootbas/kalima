import 'package:kalima/features/tracking/domain/entities/track_point.dart';

class TrackDetailsState {
  const TrackDetailsState({
    this.points = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  final List<TrackPoint> points;
  final bool isLoading;
  final String? errorMessage;

  TrackDetailsState copyWith({
    List<TrackPoint>? points,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TrackDetailsState(
      points: points ?? this.points,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}
