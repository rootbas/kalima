import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_details_cubit.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_history_cubit.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_history_state.dart';
import 'package:kalima/features/track_history/presentation/pages/track_details_page.dart';
import 'package:kalima/features/tracking/domain/entities/track.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/domain/track_analyzer.dart';

class TrackHistoryPage extends StatelessWidget {
  const TrackHistoryPage({required this.trackAnalyzer, super.key});

  final TrackAnalyzer trackAnalyzer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('История треков')),
      body: BlocConsumer<TrackHistoryCubit, TrackHistoryState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.tracks.isEmpty) {
            return const _EmptyHistory();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.tracks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final track = state.tracks[index];
              return _TrackTile(
                track: track,
                onTap: () => _openTrack(context, track),
              );
            },
          );
        },
      ),
    );
  }

  void _openTrack(BuildContext context, Track track) {
    final repository = context.read<TrackRepository>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => TrackDetailsCubit(repository, trackAnalyzer, track.id),
          child: TrackDetailsPage(track: track),
        ),
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  const _TrackTile({required this.track, required this.onTap});

  final Track track;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: track.isRecording || track.isPaused
              ? colors.tertiaryContainer
              : colors.primaryContainer,
          child: Icon(
            track.isPaused
                ? Icons.pause
                : track.isRecording
                ? Icons.radio_button_checked
                : Icons.route,
            color: track.isRecording || track.isPaused
                ? colors.tertiary
                : colors.primary,
          ),
        ),
        title: Text(_formatDate(track.startedAt)),
        subtitle: Text(
          track.isPaused
              ? 'На паузе'
              : track.isRecording
              ? 'Запись продолжается'
              : 'Длительность: ${_formatDuration(track.duration)}',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 56),
            SizedBox(height: 12),
            Text('История пока пуста'),
            SizedBox(height: 4),
            Text(
              'Создайте и завершите первый трек',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
  String twoDigits(int number) => number.toString().padLeft(2, '0');

  return '${twoDigits(value.day)}.${twoDigits(value.month)}.${value.year} '
      '${twoDigits(value.hour)}:${twoDigits(value.minute)}';
}

String _formatDuration(Duration value) {
  final hours = value.inHours;
  final minutes = value.inMinutes.remainder(60);
  final seconds = value.inSeconds.remainder(60);

  if (hours > 0) {
    return '$hoursч $minutesм';
  }
  if (minutes > 0) {
    return '$minutesм $secondsс';
  }
  return '$secondsс';
}
