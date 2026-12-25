import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_state.dart';

class TrackingCubit extends Cubit<TrackingState> {
  TrackingCubit(
    this._repository,
    this._locationSource, {
    this.batchSize = 8,
    this.batchInterval = const Duration(seconds: 1),
    this.uiThrottle = const Duration(milliseconds: 250),
  }) : super(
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
  final int batchSize;
  final Duration batchInterval;
  final Duration uiThrottle;
  StreamSubscription<List<TrackPoint>>? _pointsSubscription;
  StreamSubscription<TrackPoint>? _locationSubscription;
  Timer? _noSignalTimer;
  Timer? _batchTimer;
  Timer? _uiTimer;
  final List<TrackPoint> _pendingPoints = [];
  Future<void>? _flushFuture;
  List<TrackPoint>? _latestWatchedPoints;
  DateTime? _lastUiEmitAt;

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
    await _flushPoints();
    _cancelNoSignalTimer();
    await _syncPointsFromRepository(track.id);
    _flushUiPoints();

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
    await _flushPoints();
    _cancelNoSignalTimer();
    await _syncPointsFromRepository(track.id);
    _flushUiPoints();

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
    _cancelBatchTimer();
    _pendingPoints.clear();
    _cancelNoSignalTimer();
    _cancelUiTimer();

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
            _latestWatchedPoints = points;
            if (state.isRecording && points.isNotEmpty) {
              _restartNoSignalTimer();
            }
            _scheduleUiPoints();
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
      _enqueuePoint,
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

  void _enqueuePoint(TrackPoint point) {
    if (state.currentTrack == null || !state.isRecording) {
      return;
    }

    _pendingPoints.add(point);
    final shouldFlushNow =
        _pendingPoints.length >= batchSize ||
        (state.points.isEmpty && _pendingPoints.length == 1);
    if (shouldFlushNow) {
      unawaited(_flushPoints());
      return;
    }

    _batchTimer ??= Timer(batchInterval, () {
      _batchTimer = null;
      unawaited(_flushPoints());
    });
  }

  Future<void> _flushPoints() {
    final inFlight = _flushFuture;
    if (inFlight != null) {
      return inFlight.then((_) {
        if (_pendingPoints.isEmpty) {
          return Future<void>.value();
        }
        return _flushPoints();
      });
    }

    final future = _flushPendingPoints().whenComplete(() {
      _flushFuture = null;
    });
    _flushFuture = future;
    return future;
  }

  Future<void> _flushPendingPoints() async {
    _cancelBatchTimer();

    while (_pendingPoints.isNotEmpty) {
      final track = state.currentTrack;
      if (track == null) {
        _pendingPoints.clear();
        return;
      }

      final batch = List<TrackPoint>.of(_pendingPoints);
      _pendingPoints.clear();
      try {
        await _repository.addPoints(track.id, batch);
      } on Object {
        emit(state.copyWith(errorMessage: 'Не удалось сохранить новую точку'));
      }
    }
  }

  void _scheduleUiPoints() {
    final lastEmit = _lastUiEmitAt;
    if (lastEmit == null ||
        DateTime.now().difference(lastEmit) >= uiThrottle) {
      _flushUiPoints();
      return;
    }

    _uiTimer ??= Timer(uiThrottle, _flushUiPoints);
  }

  void _flushUiPoints() {
    _cancelUiTimer();
    if (isClosed) {
      return;
    }
    final points = _latestWatchedPoints;
    if (points == null) {
      return;
    }

    _lastUiEmitAt = DateTime.now();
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
  }

  Future<void> _syncPointsFromRepository(String trackId) async {
    _latestWatchedPoints = await _repository.getPoints(trackId);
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

  void _cancelBatchTimer() {
    _batchTimer?.cancel();
    _batchTimer = null;
  }

  void _cancelUiTimer() {
    _uiTimer?.cancel();
    _uiTimer = null;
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
    _cancelUiTimer();
    await _stopLocationStream();
    await _flushPoints();
    await _pointsSubscription?.cancel();
    return super.close();
  }
}
