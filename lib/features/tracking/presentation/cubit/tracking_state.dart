import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

enum LocationIssue { none, permissionDenied, serviceDisabled, noSignal }

class TrackingState {
  const TrackingState({
    this.currentTrack,
    this.points = const [],
    this.isRecording = false,
    this.isPaused = false,
    this.isLoading = true,
    this.isWaitingForGps = false,
    this.locationKind = LocationSourceKind.demo,
    this.continuesInBackground = false,
    this.locationIssue = LocationIssue.none,
    this.errorMessage,
  });

  final Track? currentTrack;
  final List<TrackPoint> points;
  final bool isRecording;
  final bool isPaused;
  final bool isLoading;
  final bool isWaitingForGps;
  final LocationSourceKind locationKind;
  final bool continuesInBackground;
  final LocationIssue locationIssue;
  final String? errorMessage;

  bool get hasActiveSession => isRecording || isPaused;

  TrackingState copyWith({
    Track? currentTrack,
    List<TrackPoint>? points,
    bool? isRecording,
    bool? isPaused,
    bool? isLoading,
    bool? isWaitingForGps,
    LocationSourceKind? locationKind,
    bool? continuesInBackground,
    LocationIssue? locationIssue,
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
      isPaused: isPaused ?? this.isPaused,
      isLoading: isLoading ?? this.isLoading,
      isWaitingForGps: isWaitingForGps ?? this.isWaitingForGps,
      locationKind: locationKind ?? this.locationKind,
      continuesInBackground:
          continuesInBackground ?? this.continuesInBackground,
      locationIssue: locationIssue ?? this.locationIssue,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}
