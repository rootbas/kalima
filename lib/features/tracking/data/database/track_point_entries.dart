import 'package:drift/drift.dart';

@DataClassName('TrackPointRow')
class TrackPointEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get trackId => text()();

  RealColumn get latitude => real()();

  RealColumn get longitude => real()();

  DateTimeColumn get recordedAt => dateTime()();
}
