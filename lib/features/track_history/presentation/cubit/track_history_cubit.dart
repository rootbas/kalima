import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_history_state.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';

class TrackHistoryCubit extends Cubit<TrackHistoryState> {
  TrackHistoryCubit(this._repository) : super(const TrackHistoryState()) {
    _subscription = _repository.watchTracks().listen(
      (tracks) {
        emit(state.copyWith(tracks: tracks, isLoading: false));
      },
      onError: (Object error, StackTrace stackTrace) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: 'Не удалось загрузить историю',
          ),
        );
      },
    );
  }

  final TrackRepository _repository;
  late final StreamSubscription<List<Track>> _subscription;

  Future<void> deleteTrack(String trackId) async {
    try {
      await _repository.deleteTrack(trackId);
    } on Object {
      emit(state.copyWith(errorMessage: 'Не удалось удалить трек'));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
