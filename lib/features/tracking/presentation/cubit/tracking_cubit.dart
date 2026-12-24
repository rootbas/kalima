import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_state.dart';

class TrackingCubit extends Cubit<TrackingState> {
  TrackingCubit(this._repository, this._locationSource)
    : super(
        TrackingState(
          locationKind: _locationSource.kind,
          continuesInBackground: _locationSource.continuesInBackground,
        ),
      ) {
    unawaited(_restoreActiveTrack());
  }

  static const _noSignalTimeout = Duration(seconds: 8);

  final TrackRepository _repository;
  final LocationSource _locationSource;
  StreamSubscription<List<TrackPoint>>? _pointsSubscription;
  StreamSubscription<TrackPoint>? _locationSubscription;
  Timer? _noSignalTimer;

  Future<void> _restoreActiveTrack() async {
    try {
      final activeTrack = await _repository.getActiveTrack();

      if (activeTrack == null) {
        emit(state.copyWith(isLoading: false, clearError: true));
        return;
      }

      await _watchPoints(activeTrack.id);
      final paused = activeTrack.isPaused;
      emit(
        state.copyWith(
          currentTrack: activeTrack,
          isRecording: !paused,
          isPaused: paused,
          isLoading: false,
          clearError: true,
        ),
      );
      if (!paused) {
        await _startLocationStream();
      }
    } on Object catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          isRecording: false,
          isPaused: false,
          errorMessage: _mapError(error),
          locationIssue: _mapIssue(error),
        ),
      );
    }
  }

  Future<void> startRecording() async {
    if (state.hasActiveSession) {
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
          isPaused: false,
          isLoading: false,
          isWaitingForGps: true,
          locationIssue: LocationIssue.none,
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
          isPaused: false,
          isWaitingForGps: false,
          errorMessage: _mapError(error),
          locationIssue: _mapIssue(error),
        ),
      );
    }
  }

  Future<void> pauseRecording() async {
    final track = state.currentTrack;
    if (!state.isRecording || track == null) {
      return;
    }

    await _stopLocationStream();
    _cancelNoSignalTimer();

    try {
      final pausedTrack = await _repository.pauseTrack(track.id);
      emit(
        state.copyWith(
          currentTrack: pausedTrack,
          isRecording: false,
          isPaused: true,
          isWaitingForGps: false,
          locationIssue: LocationIssue.none,
          clearError: true,
        ),
      );
    } on Object {
      emit(
        state.copyWith(errorMessage: 'Не удалось поставить запись на паузу'),
      );
    }
  }

  Future<void> resumeRecording() async {
    final track = state.currentTrack;
    if (!state.isPaused || track == null) {
      return;
    }

    try {
      await _locationSource.ensureReady();
      final resumedTrack = await _repository.resumeTrack(track.id);
      emit(
        state.copyWith(
          currentTrack: resumedTrack,
          isRecording: true,
          isPaused: false,
          isWaitingForGps: state.points.isEmpty,
          locationIssue: LocationIssue.none,
          clearError: true,
        ),
      );
      await _startLocationStream();
    } on Object catch (error) {
      emit(
        state.copyWith(
          errorMessage: _mapError(error),
          locationIssue: _mapIssue(error),
        ),
      );
    }
  }

  Future<void> stopRecording() async {
    final track = state.currentTrack;
    if (!state.hasActiveSession || track == null) {
      return;
    }

    await _stopLocationStream();
    _cancelNoSignalTimer();

    try {
      final finishedTrack = await _repository.finishTrack(track.id);
      emit(
        state.copyWith(
          currentTrack: finishedTrack,
          isRecording: false,
          isPaused: false,
          isWaitingForGps: false,
          locationIssue: LocationIssue.none,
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
    _cancelNoSignalTimer();

    try {
      await _pointsSubscription?.cancel();
      _pointsSubscription = null;
      await _repository.deleteTrack(track.id);
      emit(
        state.copyWith(
          points: const [],
          isRecording: false,
          isPaused: false,
          isWaitingForGps: false,
          locationIssue: LocationIssue.none,
          clearCurrentTrack: true,
          clearError: true,
        ),
      );
    } on Object {
      emit(state.copyWith(errorMessage: 'Не удалось удалить трек'));
    }
  }

  Future<void> onAppLifecycleChanged(AppLifecycleState lifecycle) async {
    switch (lifecycle) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        if (state.isRecording && !_locationSource.continuesInBackground) {
          await pauseRecording();
        }
      case AppLifecycleState.resumed:
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _watchPoints(String trackId) async {
    await _pointsSubscription?.cancel();
    _pointsSubscription = _repository
        .watchPoints(trackId)
        .listen(
          (points) {
            emit(
              state.copyWith(
                points: points,
                isWaitingForGps: state.isRecording && points.isEmpty,
                locationIssue: points.isNotEmpty
                    ? LocationIssue.none
                    : state.locationIssue,
                clearError: points.isNotEmpty,
              ),
            );
            if (state.isRecording && points.isNotEmpty) {
              _restartNoSignalTimer();
            }
          },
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

    emit(
      state.copyWith(
        isWaitingForGps: state.points.isEmpty,
        locationIssue: LocationIssue.none,
      ),
    );
    _restartNoSignalTimer();

    _locationSubscription = _locationSource.watchPositions().listen(
      (point) => unawaited(_persistPoint(point)),
      onError: (Object error, StackTrace stackTrace) {
        emit(
          state.copyWith(
            errorMessage: _mapError(error),
            locationIssue: _mapIssue(error),
          ),
        );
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

  void _restartNoSignalTimer() {
    _cancelNoSignalTimer();
    if (!state.isRecording) {
      return;
    }

    _noSignalTimer = Timer(_noSignalTimeout, () {
      if (!state.isRecording) {
        return;
      }
      emit(
        state.copyWith(
          isWaitingForGps: false,
          locationIssue: LocationIssue.noSignal,
        ),
      );
    });
  }

  void _cancelNoSignalTimer() {
    _noSignalTimer?.cancel();
    _noSignalTimer = null;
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

  LocationIssue _mapIssue(Object error) {
    if (error is LocationPermissionDeniedException) {
      return LocationIssue.permissionDenied;
    }
    if (error is LocationDisabledException) {
      return LocationIssue.serviceDisabled;
    }
    return LocationIssue.none;
  }

  @override
  Future<void> close() async {
    _cancelNoSignalTimer();
    await _stopLocationStream();
    await _pointsSubscription?.cancel();
    return super.close();
  }
}
