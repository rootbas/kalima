import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/data/repositories/track_repository_impl.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';

void main() {
  late AppDatabase database;
  late TrackRepositoryImpl repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = TrackRepositoryImpl(database);
  });

  tearDown(() => database.close());

  test('создаёт и завершает сессию трека', () async {
    final created = await repository.createTrack();

    expect(created.status, TrackStatus.recording);
    expect((await repository.getActiveTrack())?.id, created.id);

    final finished = await repository.finishTrack(created.id);

    expect(finished.status, TrackStatus.finished);
    expect(finished.finishedAt, isNotNull);
    expect(await repository.getActiveTrack(), isNull);
  });

  test('ставит трек на паузу и продолжает запись', () async {
    final created = await repository.createTrack();

    final paused = await repository.pauseTrack(created.id);
    expect(paused.status, TrackStatus.paused);
    expect((await repository.getActiveTrack())?.id, created.id);
    expect((await repository.getActiveTrack())?.status, TrackStatus.paused);

    final resumed = await repository.resumeTrack(created.id);
    expect(resumed.status, TrackStatus.recording);
    expect((await repository.getActiveTrack())?.status, TrackStatus.recording);
  });

  test('сохраняет точку и отправляет новый снимок из Drift', () async {
    final track = await repository.createTrack();
    final point = TrackPoint(
      latitude: 55.751244,
      longitude: 37.618423,
      recordedAt: DateTime(2026),
    );
    final iterator = StreamIterator(repository.watchPoints(track.id));

    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current, isEmpty);

    final nextEmission = iterator.moveNext();
    await repository.addPoint(track.id, point);

    expect(await nextEmission, isTrue);
    expect(iterator.current.single.latitude, point.latitude);
    expect(await repository.getPoints(track.id), hasLength(1));

    await iterator.cancel();
  });

  test('пишет пачку точек одним обновлением watchPoints', () async {
    final track = await repository.createTrack();
    final points = [
      TrackPoint(
        latitude: 55.75,
        longitude: 37.61,
        recordedAt: DateTime(2026, 1, 1, 12),
      ),
      TrackPoint(
        latitude: 55.76,
        longitude: 37.62,
        recordedAt: DateTime(2026, 1, 1, 12, 0, 1),
      ),
    ];
    final iterator = StreamIterator(repository.watchPoints(track.id));

    expect(await iterator.moveNext(), isTrue);
    expect(iterator.current, isEmpty);

    final nextEmission = iterator.moveNext();
    await repository.addPoints(track.id, points);

    expect(await nextEmission, isTrue);
    expect(iterator.current, hasLength(2));
    expect(await repository.getPoints(track.id), hasLength(2));

    await iterator.cancel();
  });

  test('удаляет выбранный трек вместе с его точками', () async {
    final firstTrack = await repository.createTrack();
    final secondTrack = await repository.createTrack();
    final point = TrackPoint(
      latitude: 55.751244,
      longitude: 37.618423,
      recordedAt: DateTime(2026),
    );

    await repository.addPoint(firstTrack.id, point);
    await repository.addPoint(secondTrack.id, point);
    await repository.deleteTrack(firstTrack.id);

    final remainingTracks = await repository.watchTracks().first;

    expect(await repository.getPoints(firstTrack.id), isEmpty);
    expect(await repository.getPoints(secondTrack.id), hasLength(1));
    expect(remainingTracks.map((track) => track.id), [secondTrack.id]);
  });
}
