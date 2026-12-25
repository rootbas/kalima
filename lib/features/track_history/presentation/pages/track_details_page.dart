import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_details_cubit.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_details_state.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/entities/track_analysis.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/presentation/widgets/track_map.dart';

class TrackDetailsPage extends StatelessWidget {
  const TrackDetailsPage({required this.track, super.key});

  final Track track;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Детали трека')),
      body: BlocListener<TrackDetailsCubit, TrackDetailsState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        child: BlocSelector<TrackDetailsCubit, TrackDetailsState, bool>(
          selector: (state) => state.isLoading,
          builder: (context, isLoading) {
            if (isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  Expanded(
                    child: BlocSelector<
                      TrackDetailsCubit,
                      TrackDetailsState,
                      List<TrackPoint>
                    >(
                      selector: (state) => state.previewPoints,
                      builder: (context, points) => TrackMap(points: points),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DetailRow(label: 'Идентификатор', value: track.id),
                          _DetailRow(
                            label: 'Статус',
                            value: track.isPaused
                                ? 'На паузе'
                                : track.isRecording
                                ? 'Записывается'
                                : 'Завершён',
                          ),
                          BlocSelector<
                            TrackDetailsCubit,
                            TrackDetailsState,
                            _DetailsMetrics
                          >(
                            selector: (state) => _DetailsMetrics(
                              pointCount: state.points.length,
                              stats: state.stats,
                              isAnalyzing: state.isAnalyzing,
                            ),
                            builder: (context, metrics) {
                              return Column(
                                children: [
                                  _DetailRow(
                                    label: 'GPS-точек',
                                    value: '${metrics.pointCount}',
                                  ),
                                  _DetailRow(
                                    label: 'Дистанция',
                                    value: metrics.isAnalyzing
                                        ? 'Считаем…'
                                        : _formatDistance(
                                            metrics.stats?.distanceMeters,
                                          ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  BlocSelector<TrackDetailsCubit, TrackDetailsState, String?>(
                    selector: (state) => state.gpx,
                    builder: (context, gpx) {
                      return OutlinedButton.icon(
                        onPressed: gpx == null
                            ? null
                            : () => _copyGpx(context, gpx),
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('Скопировать GPX'),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _copyGpx(BuildContext context, String gpx) async {
    await Clipboard.setData(ClipboardData(text: gpx));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('GPX скопирован')));
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsMetrics {
  const _DetailsMetrics({
    required this.pointCount,
    required this.stats,
    required this.isAnalyzing,
  });

  final int pointCount;
  final TrackStats? stats;
  final bool isAnalyzing;

  @override
  bool operator ==(Object other) {
    return other is _DetailsMetrics &&
        other.pointCount == pointCount &&
        other.stats == stats &&
        other.isAnalyzing == isAnalyzing;
  }

  @override
  int get hashCode => Object.hash(pointCount, stats, isAnalyzing);
}

String _formatDistance(double? meters) {
  if (meters == null) {
    return '—';
  }
  if (meters < 1000) {
    return '${meters.round()} м';
  }
  return '${(meters / 1000).toStringAsFixed(2)} км';
}
