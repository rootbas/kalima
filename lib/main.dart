import 'package:flutter/widgets.dart';
import 'package:kalima/app/trail_log_app.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/data/location/location_source_factory.dart';
import 'package:kalima/features/tracking/data/repositories/track_repository_impl.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.defaults();
  final trackRepository = TrackRepositoryImpl(database);
  final locationSource = createDefaultLocationSource();

  runApp(
    TrailLogApp(
      trackRepository: trackRepository,
      locationSource: locationSource,
    ),
  );
}
