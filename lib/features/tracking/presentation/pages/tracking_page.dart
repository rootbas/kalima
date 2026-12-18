import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_history_cubit.dart';
import 'package:kalima/features/track_history/presentation/pages/track_history_page.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_cubit.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_state.dart';
import 'package:kalima/features/tracking/presentation/widgets/track_preview.dart';

class TrackingPage extends StatelessWidget {
  const TrackingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TrailLog'),
        actions: [
          IconButton(
            onPressed: () => _openHistory(context),
            tooltip: 'История',
            icon: const Icon(Icons.history),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child:
                BlocSelector<TrackingCubit, TrackingState, LocationSourceKind>(
                  selector: (state) => state.locationKind,
                  builder: (context, kind) {
                    final isGps = kind == LocationSourceKind.gps;
                    return Chip(
                      avatar: Icon(
                        isGps ? Icons.gps_fixed : Icons.science_outlined,
                        size: 18,
                      ),
                      label: Text(isGps ? 'GPS' : 'Demo'),
                      side: BorderSide.none,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .secondaryContainer,
                    );
                  },
                ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              avatar: const Icon(Icons.storage_outlined, size: 18),
              label: const Text('Drift'),
              side: BorderSide.none,
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
            ),
          ),
        ],
      ),
      body: BlocConsumer<TrackingCubit, TrackingState>(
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

          final lastPoint = state.points.lastOrNull;
          final isDemo = state.locationKind == LocationSourceKind.demo;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text(
                state.isRecording
                    ? state.isWaitingForGps
                          ? 'Ожидание GPS…'
                          : 'Запись идёт'
                    : state.currentTrack == null
                    ? 'Готов к новой записи'
                    : 'Трек завершён',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                isDemo
                    ? 'На этой платформе используется демо-источник координат. '
                          'На Android/iOS будут реальные GPS-точки.'
                    : 'Координаты пишутся через LocationSource → Repository → Drift.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 20),
              TrackPreview(points: state.points),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MetricCard(
                      label: 'Точек',
                      value: '${state.points.length}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricCard(
                      label: 'Последняя широта',
                      value: lastPoint?.latitude.toStringAsFixed(5) ?? '—',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('recordButton'),
                onPressed: state.isRecording
                    ? context.read<TrackingCubit>().stopRecording
                    : context.read<TrackingCubit>().startRecording,
                icon: Icon(state.isRecording ? Icons.stop : Icons.play_arrow),
                label: Text(state.isRecording ? 'Остановить' : 'Старт'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: state.currentTrack == null
                    ? null
                    : context.read<TrackingCubit>().deleteCurrentTrack,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Удалить текущий трек'),
              ),
              const SizedBox(height: 24),
              const _ArchitectureCard(),
            ],
          );
        },
      ),
    );
  }

  void _openHistory(BuildContext context) {
    final repository = context.read<TrackRepository>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => TrackHistoryCubit(repository),
          child: const TrackHistoryPage(),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _ArchitectureCard extends StatelessWidget {
  const _ArchitectureCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Путь данных',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 12),
            Text(
              'Экран → TrackingCubit → LocationSource + TrackRepository\n'
              '→ Drift → Stream → Cubit → Экран',
            ),
            SizedBox(height: 8),
            Text(
              'На Android/iOS — реальный GPS. На desktop/тестах — demo-источник.',
            ),
          ],
        ),
      ),
    );
  }
}
