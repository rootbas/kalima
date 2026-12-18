import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:kalima/features/tracking/data/database/track_point_entries.dart';
import 'package:kalima/features/tracking/data/database/tracks.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Tracks, TrackPointEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  AppDatabase.defaults() : super(driftDatabase(name: 'trail_log'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onUpgrade: (migrator, from, to) async {
        if (from < 2) {
          await migrator.createTable(tracks);
          await customStatement('''
            INSERT INTO tracks (id, started_at, finished_at, status)
            SELECT track_id, MIN(recorded_at), MAX(recorded_at), 'finished'
            FROM track_point_entries
            GROUP BY track_id
          ''');
        }
        // v3: TrackStatus.paused is stored in the existing TEXT status column.
      },
    );
  }
}
