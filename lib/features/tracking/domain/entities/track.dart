enum TrackStatus { recording, paused, finished }

class Track {
  const Track({
    required this.id,
    required this.startedAt,
    required this.status,
    this.finishedAt,
  });

  final String id;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final TrackStatus status;

  bool get isRecording => status == TrackStatus.recording;

  bool get isPaused => status == TrackStatus.paused;

  bool get isActive =>
      status == TrackStatus.recording || status == TrackStatus.paused;

  Duration get duration {
    return (finishedAt ?? DateTime.now()).difference(startedAt);
  }
}
