import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/features/track_history/presentation/cubit/track_history_cubit.dart';
import 'package:kalima/features/track_history/presentation/pages/track_history_page.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/domain/track_analyzer.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_cubit.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_state.dart';
import 'package:kalima/features/tracking/presentation/widgets/track_map.dart';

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
      body: BlocListener<TrackingCubit, TrackingState>(
        listenWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage &&
            current.errorMessage != null,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        child: BlocSelector<TrackingCubit, TrackingState, bool>(
          selector: (state) => state.isLoading,
          builder: (context, isLoading) {
            if (isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                children: [
                  _StatusHeader(),
                  SizedBox(height: 12),
                  Expanded(child: _LivePreview()),
                  SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      children: [
                        _LiveMetrics(),
                        SizedBox(height: 20),
                        _RecordingControls(),
                        SizedBox(height: 24),
                        _ArchitectureCard(),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openHistory(BuildContext context) {
    final repository = context.read<TrackRepository>();
    final analyzer = context.read<TrackAnalyzer>();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => TrackHistoryCubit(repository),
          child: TrackHistoryPage(trackAnalyzer: analyzer),
        ),
      ),
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TrackingCubit, TrackingState, _StatusView>(
      selector: (state) => _StatusView(
        isPaused: state.isPaused,
        isRecording: state.isRecording,
        isWaitingForGps: state.isWaitingForGps,
        locationIssue: state.locationIssue,
        hasTrack: state.currentTrack != null,
        locationKind: state.locationKind,
        continuesInBackground: state.continuesInBackground,
      ),
      builder: (context, status) {
        final isDemo = status.locationKind == LocationSourceKind.demo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _statusTitle(status),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              isDemo
                  ? 'На этой платформе используется демо-источник координат. '
                        'На Android/iOS будут реальные GPS-точки.'
                  : status.continuesInBackground
                  ? 'На Android запись продолжается через foreground service, '
                        'даже если свернуть приложение.'
                  : 'Координаты пишутся через LocationSource → Repository → Drift.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        );
      },
    );
  }

  String _statusTitle(_StatusView status) {
    if (status.isPaused) {
      return 'Пауза';
    }
    if (status.isRecording) {
      return switch (status.locationIssue) {
        LocationIssue.permissionDenied => 'Нет разрешения',
        LocationIssue.serviceDisabled => 'GPS выключен',
        LocationIssue.noSignal => 'Нет сигнала',
        LocationIssue.none =>
          status.isWaitingForGps ? 'Ожидание GPS…' : 'Запись идёт',
      };
    }
    if (status.locationIssue == LocationIssue.permissionDenied) {
      return 'Нет разрешения';
    }
    if (status.locationIssue == LocationIssue.serviceDisabled) {
      return 'GPS выключен';
    }
    if (!status.hasTrack) {
      return 'Готов к новой записи';
    }
    return 'Трек завершён';
  }
}

class _LivePreview extends StatelessWidget {
  const _LivePreview();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TrackingCubit, TrackingState, List<TrackPoint>>(
      selector: (state) => state.points,
      builder: (context, points) => TrackMap(points: points),
    );
  }
}

class _LiveMetrics extends StatelessWidget {
  const _LiveMetrics();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TrackingCubit, TrackingState, _MetricsView>(
      selector: (state) => _MetricsView(
        count: state.points.length,
        latitude: state.points.lastOrNull?.latitude,
      ),
      builder: (context, metrics) {
        return Row(
          children: [
            Expanded(
              child: _MetricCard(label: 'Точек', value: '${metrics.count}'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                label: 'Последняя широта',
                value: metrics.latitude?.toStringAsFixed(5) ?? '—',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecordingControls extends StatelessWidget {
  const _RecordingControls();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<TrackingCubit, TrackingState, _ControlsView>(
      selector: (state) => _ControlsView(
        isRecording: state.isRecording,
        isPaused: state.isPaused,
        canDelete: state.currentTrack != null,
      ),
      builder: (context, controls) {
        final cubit = context.read<TrackingCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controls.isRecording) ...[
              FilledButton.icon(
                key: const Key('pauseButton'),
                onPressed: cubit.pauseRecording,
                icon: const Icon(Icons.pause),
                label: const Text('Пауза'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('recordButton'),
                onPressed: cubit.stopRecording,
                icon: const Icon(Icons.stop),
                label: const Text('Остановить'),
              ),
            ] else if (controls.isPaused) ...[
              FilledButton.icon(
                key: const Key('resumeButton'),
                onPressed: cubit.resumeRecording,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Продолжить'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('recordButton'),
                onPressed: cubit.stopRecording,
                icon: const Icon(Icons.stop),
                label: const Text('Остановить'),
              ),
            ] else
              FilledButton.icon(
                key: const Key('recordButton'),
                onPressed: cubit.startRecording,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Старт'),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: controls.canDelete ? cubit.deleteCurrentTrack : null,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Удалить текущий трек'),
            ),
          ],
        );
      },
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
              'Точки пишутся пачками, UI обновляется не чаще 4 раз в секунду. '
              'Длинный трек и GPX считаются в isolate.',
            ),
            SizedBox(height: 8),
            Text(
              'Android: свой MethodChannel/EventChannel и foreground service. '
              'iOS: geolocator. Desktop/тесты: demo-источник.',
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusView {
  const _StatusView({
    required this.isPaused,
    required this.isRecording,
    required this.isWaitingForGps,
    required this.locationIssue,
    required this.hasTrack,
    required this.locationKind,
    required this.continuesInBackground,
  });

  final bool isPaused;
  final bool isRecording;
  final bool isWaitingForGps;
  final LocationIssue locationIssue;
  final bool hasTrack;
  final LocationSourceKind locationKind;
  final bool continuesInBackground;

  @override
  bool operator ==(Object other) {
    return other is _StatusView &&
        other.isPaused == isPaused &&
        other.isRecording == isRecording &&
        other.isWaitingForGps == isWaitingForGps &&
        other.locationIssue == locationIssue &&
        other.hasTrack == hasTrack &&
        other.locationKind == locationKind &&
        other.continuesInBackground == continuesInBackground;
  }

  @override
  int get hashCode => Object.hash(
    isPaused,
    isRecording,
    isWaitingForGps,
    locationIssue,
    hasTrack,
    locationKind,
    continuesInBackground,
  );
}

class _MetricsView {
  const _MetricsView({required this.count, required this.latitude});

  final int count;
  final double? latitude;

  @override
  bool operator ==(Object other) {
    return other is _MetricsView &&
        other.count == count &&
        other.latitude == latitude;
  }

  @override
  int get hashCode => Object.hash(count, latitude);
}

class _ControlsView {
  const _ControlsView({
    required this.isRecording,
    required this.isPaused,
    required this.canDelete,
  });

  final bool isRecording;
  final bool isPaused;
  final bool canDelete;

  @override
  bool operator ==(Object other) {
    return other is _ControlsView &&
        other.isRecording == isRecording &&
        other.isPaused == isPaused &&
        other.canDelete == canDelete;
  }

  @override
  int get hashCode => Object.hash(isRecording, isPaused, canDelete);
}
