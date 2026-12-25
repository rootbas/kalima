import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

abstract interface class TrackRepository {
  Future<Track> createTrack();

  Future<Track> pauseTrack(String trackId);

  Future<Track> resumeTrack(String trackId);

  Future<Track> finishTrack(String trackId);

  Future<Track?> getActiveTrack();

  Stream<List<Track>> watchTracks();

  Future<List<TrackPoint>> getPoints(String trackId);

  Stream<List<TrackPoint>> watchPoints(String trackId);

  Future<void> addPoint(String trackId, TrackPoint point);

  Future<void> addPoints(String trackId, List<TrackPoint> points);

  Future<void> deleteTrack(String trackId);
}
