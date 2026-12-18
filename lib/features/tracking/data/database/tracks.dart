import 'package:drift/drift.dart';

@DataClassName('TrackRow')
class Tracks extends Table {
  TextColumn get id => text()();

  DateTimeColumn get startedAt => dateTime()();

  DateTimeColumn get finishedAt => dateTime().nullable()();

  TextColumn get status => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
