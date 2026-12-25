import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/data/repositories/track_repository_impl.dart';
import 'package:flutter/widgets.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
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

  test('пауза не пишет новые точки, resume снова пишет', () async {
    final locationSource = FakeLocationSource();
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();
    await cubit.stream.firstWhere((state) => state.points.isNotEmpty);

    await cubit.pauseRecording();
    expect(cubit.state.isPaused, isTrue);
    expect(cubit.state.isRecording, isFalse);

    final pausedCount = cubit.state.points.length;
    locationSource.emit(
      TrackPoint(
        latitude: 55.76,
        longitude: 37.62,
        recordedAt: DateTime(2026, 1, 2),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.points, hasLength(pausedCount));

    await cubit.resumeRecording();
    await cubit.stream.firstWhere(
      (state) => state.isRecording && state.points.length > pausedCount,
    );
    expect(cubit.state.isPaused, isFalse);
  });

  test('сворачивание приложения ставит запись на паузу', () async {
    final locationSource = FakeLocationSource();
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();
    await cubit.stream.firstWhere((state) => state.points.isNotEmpty);

    await cubit.onAppLifecycleChanged(AppLifecycleState.paused);

    expect(cubit.state.isPaused, isTrue);
    expect((await repository.getActiveTrack())?.status, TrackStatus.paused);
  });

  test('на Android сворачивание не ставит запись на паузу', () async {
    final locationSource = FakeLocationSource(
      kind: LocationSourceKind.gps,
      continuesInBackground: true,
    );
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();
    await cubit.stream.firstWhere((state) => state.points.isNotEmpty);

    await cubit.onAppLifecycleChanged(AppLifecycleState.paused);

    expect(cubit.state.isRecording, isTrue);
    expect(cubit.state.isPaused, isFalse);
    expect((await repository.getActiveTrack())?.status, TrackStatus.recording);
  });

  test('стоп сбрасывает буфер точек в Drift', () async {
    final locationSource = FakeLocationSource();
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(
      repository,
      locationSource,
      batchSize: 8,
      batchInterval: const Duration(seconds: 5),
    );
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    await cubit.startRecording();
    await cubit.stream.firstWhere((state) => state.points.isNotEmpty);

    locationSource.emit(
      TrackPoint(
        latitude: 55.76,
        longitude: 37.62,
        recordedAt: DateTime(2026, 1, 2),
      ),
    );
    locationSource.emit(
      TrackPoint(
        latitude: 55.77,
        longitude: 37.63,
        recordedAt: DateTime(2026, 1, 3),
      ),
    );

    await cubit.stopRecording();

    final trackId = cubit.state.currentTrack!.id;
    expect(await repository.getPoints(trackId), hasLength(3));
    expect(cubit.state.points, hasLength(3));
  });

  test('восстанавливает paused-трек без автостарта записи', () async {
    final created = await repository.createTrack();
    await repository.pauseTrack(created.id);

    final locationSource = FakeLocationSource();
    addTearDown(locationSource.dispose);

    final cubit = TrackingCubit(repository, locationSource);
    addTearDown(cubit.close);
    await cubit.stream.firstWhere((state) => !state.isLoading);

    expect(cubit.state.isPaused, isTrue);
    expect(cubit.state.isRecording, isFalse);
    expect(cubit.state.currentTrack?.id, created.id);
  });
}
