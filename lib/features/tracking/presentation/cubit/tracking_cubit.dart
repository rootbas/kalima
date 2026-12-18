import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_state.dart';

class TrackingCubit extends Cubit<TrackingState> {
  TrackingCubit(this._repository, this._locationSource)
    : super(TrackingState(locationKind: _locationSource.kind)) {
    unawaited(_restoreActiveTrack());
  }

  final TrackRepository _repository;
  final LocationSource _locationSource;
  StreamSubscription<List<TrackPoint>>? _pointsSubscription;
  StreamSubscription<TrackPoint>? _locationSubscription;

  Future<void> _restoreActiveTrack() async {
    try {
      final activeTrack = await _repository.getActiveTrack();

      if (activeTrack == null) {
        emit(state.copyWith(isLoading: false, clearError: true));
        return;
      }

      await _watchPoints(activeTrack.id);
      emit(
        state.copyWith(
          currentTrack: activeTrack,
          isRecording: true,
          isLoading: false,
          clearError: true,
        ),
      );
      await _startLocationStream();
    } on Object catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          isRecording: false,
          errorMessage: _mapError(error),
        ),
      );
    }
  }

  Future<void> startRecording() async {
    if (state.isRecording) {
      return;
    }

    try {
      await _locationSource.ensureReady();

      final track = await _repository.createTrack();
      emit(
        state.copyWith(
          currentTrack: track,
          points: const [],
          isRecording: true,
          isLoading: false,
          isWaitingForGps: true,
          clearError: true,
        ),
      );
      await _watchPoints(track.id);
      await _startLocationStream();
    } on Object catch (error) {
      await _stopLocationStream();
      emit(
        state.copyWith(
          isRecording: false,
          isWaitingForGps: false,
          errorMessage: _mapError(error),
        ),
      );
    }
  }

  Future<void> stopRecording() async {
    final track = state.currentTrack;
    if (!state.isRecording || track == null) {
      return;
    }

    await _stopLocationStream();

    try {
      final finishedTrack = await _repository.finishTrack(track.id);
      emit(
        state.copyWith(
          currentTrack: finishedTrack,
          isRecording: false,
          isWaitingForGps: false,
          clearError: true,
        ),
      );
    } on Object {
      emit(state.copyWith(errorMessage: 'Не удалось завершить трек'));
    }
  }

  Future<void> deleteCurrentTrack() async {
    final track = state.currentTrack;
    if (track == null) {
      return;
    }

    await _stopLocationStream();

    try {
      await _pointsSubscription?.cancel();
      _pointsSubscription = null;
      await _repository.deleteTrack(track.id);
      emit(
        state.copyWith(
          points: const [],
          isRecording: false,
          isWaitingForGps: false,
          clearCurrentTrack: true,
          clearError: true,
        ),
      );
    } on Object {
      emit(state.copyWith(errorMessage: 'Не удалось удалить трек'));
    }
  }

  Future<void> _watchPoints(String trackId) async {
    await _pointsSubscription?.cancel();
    _pointsSubscription = _repository
        .watchPoints(trackId)
        .listen(
          (points) => emit(
            state.copyWith(
              points: points,
              isWaitingForGps: state.isRecording && points.isEmpty,
              clearError: true,
            ),
          ),
          onError: (Object error, StackTrace stackTrace) {
            emit(
              state.copyWith(errorMessage: 'Не удалось прочитать точки трека'),
            );
          },
        );
  }

  Future<void> _startLocationStream() async {
    await _stopLocationStream();
    await _locationSource.ensureReady();

    emit(state.copyWith(isWaitingForGps: state.points.isEmpty));

    _locationSubscription = _locationSource.watchPositions().listen(
      (point) => unawaited(_persistPoint(point)),
      onError: (Object error, StackTrace stackTrace) {
        emit(state.copyWith(errorMessage: _mapError(error)));
      },
    );
  }

  Future<void> _persistPoint(TrackPoint point) async {
    final track = state.currentTrack;
    if (track == null || !state.isRecording) {
      return;
    }

    try {
      await _repository.addPoint(track.id, point);
    } on Object {
      emit(state.copyWith(errorMessage: 'Не удалось сохранить новую точку'));
    }
  }

  Future<void> _stopLocationStream() async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
  }

  String _mapError(Object error) {
    if (error is LocationPermissionDeniedException) {
      return error.message;
    }
    if (error is LocationDisabledException) {
      return error.message;
    }
    return 'Не удалось работать с геолокацией';
  }

  @override
  Future<void> close() async {
    await _stopLocationStream();
    await _pointsSubscription?.cancel();
    return super.close();
  }
}
