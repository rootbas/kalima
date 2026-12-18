import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

class TrackingState {
  const TrackingState({
    this.currentTrack,
    this.points = const [],
    this.isRecording = false,
    this.isLoading = true,
    this.isWaitingForGps = false,
    this.locationKind = LocationSourceKind.demo,
    this.errorMessage,
  });

  final Track? currentTrack;
  final List<TrackPoint> points;
  final bool isRecording;
  final bool isLoading;
  final bool isWaitingForGps;
  final LocationSourceKind locationKind;
  final String? errorMessage;

  TrackingState copyWith({
    Track? currentTrack,
    List<TrackPoint>? points,
    bool? isRecording,
    bool? isLoading,
    bool? isWaitingForGps,
    LocationSourceKind? locationKind,
    String? errorMessage,
    bool clearCurrentTrack = false,
    bool clearError = false,
  }) {
    return TrackingState(
      currentTrack: clearCurrentTrack
          ? null
          : currentTrack ?? this.currentTrack,
      points: points ?? this.points,
      isRecording: isRecording ?? this.isRecording,
      isLoading: isLoading ?? this.isLoading,
      isWaitingForGps: isWaitingForGps ?? this.isWaitingForGps,
      locationKind: locationKind ?? this.locationKind,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
