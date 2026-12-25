import 'dart:math';

import 'package:drift/drift.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart'
    as domain;
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';

class TrackRepositoryImpl implements TrackRepository {
  TrackRepositoryImpl(this._database);

  final AppDatabase _database;
  final Random _random = Random.secure();

  @override
  Future<Track> createTrack() async {
    final startedAt = DateTime.now();
    final track = Track(
      id:
          '${startedAt.microsecondsSinceEpoch}-'
          '${_random.nextInt(1 << 32)}',
      startedAt: startedAt,
      status: TrackStatus.recording,
    );

    await _database
        .into(_database.tracks)
        .insert(
          TracksCompanion.insert(
            id: track.id,
            startedAt: track.startedAt,
            status: track.status.name,
          ),
        );

    return track;
  }

  @override
  Future<Track> pauseTrack(String trackId) {
    return _updateStatus(trackId, TrackStatus.paused);
  }

  @override
  Future<Track> resumeTrack(String trackId) {
    return _updateStatus(trackId, TrackStatus.recording);
  }

  @override
  Future<Track> finishTrack(String trackId) async {
    final row = await (_database.select(
      _database.tracks,
    )..where((row) => row.id.equals(trackId))).getSingle();
    final finishedAt = DateTime.now();

    await (_database.update(
      _database.tracks,
    )..where((row) => row.id.equals(trackId))).write(
      TracksCompanion(
        finishedAt: Value(finishedAt),
        status: Value(TrackStatus.finished.name),
      ),
    );

    return Track(
      id: row.id,
      startedAt: row.startedAt,
      finishedAt: finishedAt,
      status: TrackStatus.finished,
    );
  }

  @override
  Future<Track?> getActiveTrack() async {
    final row =
        await (_database.select(_database.tracks)
              ..where(
                (row) =>
                    row.status.equals(TrackStatus.recording.name) |
                    row.status.equals(TrackStatus.paused.name),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.startedAt)])
              ..limit(1))
            .getSingleOrNull();

    return row == null ? null : _trackToDomain(row);
  }

  @override
  Stream<List<Track>> watchTracks() {
    final query = _database.select(_database.tracks)
      ..orderBy([(row) => OrderingTerm.desc(row.startedAt)]);

    return query.watch().map(
      (rows) => rows.map(_trackToDomain).toList(growable: false),
    );
  }

  @override
  Future<List<domain.TrackPoint>> getPoints(String trackId) async {
    final rows = await _pointsQuery(trackId).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Stream<List<domain.TrackPoint>> watchPoints(String trackId) {
    return _pointsQuery(trackId)
        .watch()
        .map((rows) => rows.map(_toDomain).toList(growable: false));
  }

  @override
  Future<void> addPoint(String trackId, domain.TrackPoint point) {
    return addPoints(trackId, [point]);
  }

  @override
  Future<void> addPoints(String trackId, List<domain.TrackPoint> points) async {
    if (points.isEmpty) {
      return;
    }

    await _database.batch((batch) {
      batch.insertAll(_database.trackPointEntries, [
        for (final point in points)
          TrackPointEntriesCompanion.insert(
            trackId: trackId,
            latitude: point.latitude,
            longitude: point.longitude,
            recordedAt: point.recordedAt,
          ),
      ]);
    });
  }

  @override
  Future<void> deleteTrack(String trackId) {
    return _database.transaction(() async {
      await (_database.delete(
        _database.trackPointEntries,
      )..where((row) => row.trackId.equals(trackId))).go();
      await (_database.delete(
        _database.tracks,
      )..where((row) => row.id.equals(trackId))).go();
    });
  }

  SimpleSelectStatement<$TrackPointEntriesTable, TrackPointRow> _pointsQuery(
    String trackId,
  ) {
    return _database.select(_database.trackPointEntries)
      ..where((row) => row.trackId.equals(trackId))
      ..orderBy([
        (row) => OrderingTerm.asc(row.recordedAt),
        (row) => OrderingTerm.asc(row.id),
      ]);
  }

  domain.TrackPoint _toDomain(TrackPointRow row) {
    return domain.TrackPoint(
      latitude: row.latitude,
      longitude: row.longitude,
      recordedAt: row.recordedAt,
    );
  }

  Future<Track> _updateStatus(String trackId, TrackStatus status) async {
    final row = await (_database.select(
      _database.tracks,
    )..where((row) => row.id.equals(trackId))).getSingle();

    await (_database.update(_database.tracks)
          ..where((row) => row.id.equals(trackId)))
        .write(TracksCompanion(status: Value(status.name)));

    return Track(
      id: row.id,
      startedAt: row.startedAt,
      finishedAt: row.finishedAt,
      status: status,
    );
  }

  Track _trackToDomain(TrackRow row) {
    return Track(
      id: row.id,
      startedAt: row.startedAt,
      finishedAt: row.finishedAt,
      status: TrackStatus.values.byName(row.status),
    );
  }
}
