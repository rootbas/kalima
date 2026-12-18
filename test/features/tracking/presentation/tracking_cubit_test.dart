import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/data/repositories/track_repository_impl.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_cubit.dart';

import '../../../support/fake_location_source.dart';

void main() {
  late AppDatabase database;
  late TrackRepositoryImpl repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = TrackRepositoryImpl(database);
  });

  tearDown(() => database.close());

  test('отказ в разрешении не создаёт трек', () async {
    final locationSource = FakeLocationSource(
      kind: LocationSourceKind.gps,
      ensureReadyError: const LocationPermissionDeniedException(),
    );
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();

    expect(cubit.state.isRecording, isFalse);
    expect(cubit.state.currentTrack, isNull);
    expect(cubit.state.errorMessage, contains('разрешения'));
    expect(await repository.getActiveTrack(), isNull);
  });

  test('успешный старт пишет точку из LocationSource', () async {
    final locationSource = FakeLocationSource();
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();
    await cubit.stream.firstWhere((state) => state.points.isNotEmpty);

    expect(cubit.state.isRecording, isTrue);
    expect(cubit.state.points, hasLength(1));
    expect(cubit.state.locationKind, LocationSourceKind.demo);
  });
}
