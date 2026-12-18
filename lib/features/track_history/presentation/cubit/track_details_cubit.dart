import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_details_state.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';

class TrackDetailsCubit extends Cubit<TrackDetailsState> {
  TrackDetailsCubit(TrackRepository repository, String trackId)
    : super(const TrackDetailsState()) {
    _subscription = repository
        .watchPoints(trackId)
        .listen(
          (points) {
            emit(state.copyWith(points: points, isLoading: false));
          },
          onError: (Object error, StackTrace stackTrace) {
            emit(
              state.copyWith(
                isLoading: false,
                errorMessage: 'Не удалось загрузить точки трека',
              ),
            );
          },
        );
  }

  late final StreamSubscription<List<TrackPoint>> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
