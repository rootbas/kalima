import 'package:kalima/features/tracking/domain/entities/track.dart';

class TrackHistoryState {
  const TrackHistoryState({
    this.tracks = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  final List<Track> tracks;
  final bool isLoading;
  final String? errorMessage;

  TrackHistoryState copyWith({
    List<Track>? tracks,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TrackHistoryState(
      tracks: tracks ?? this.tracks,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}
