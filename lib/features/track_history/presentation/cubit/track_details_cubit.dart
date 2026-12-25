import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_details_state.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/domain/track_analyzer.dart';

class TrackDetailsCubit extends Cubit<TrackDetailsState> {
  TrackDetailsCubit(TrackRepository repository, this._analyzer, String trackId)
    : super(const TrackDetailsState()) {
    _subscription = repository
        .watchPoints(trackId)
        .listen(
          (points) {
            emit(
              state.copyWith(
                points: points,
                previewPoints: points,
                isLoading: false,
                isAnalyzing: true,
              ),
            );
            unawaited(_analyze(points));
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

  final TrackAnalyzer _analyzer;
  late final StreamSubscription<List<TrackPoint>> _subscription;
  int _analysisGeneration = 0;

  Future<void> _analyze(List<TrackPoint> points) async {
    final generation = ++_analysisGeneration;
    try {
      final analysis = await _analyzer.analyze(points);
      if (isClosed || generation != _analysisGeneration) {
        return;
      }
      emit(
        state.copyWith(
          previewPoints: analysis.previewPoints,
          stats: analysis.stats,
          gpx: analysis.gpx,
          isAnalyzing: false,
        ),
      );
    } on Object {
      if (isClosed || generation != _analysisGeneration) {
        return;
      }
      emit(
        state.copyWith(
          isAnalyzing: false,
          errorMessage: 'Не удалось обработать трек',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
