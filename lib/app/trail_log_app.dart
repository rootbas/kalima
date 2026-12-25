import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kalima/app/theme/dracula_theme.dart';
import 'package:kalima/app/tracking_lifecycle_scope.dart';
import 'package:kalima/features/tracking/data/isolate_track_analyzer.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';
import 'package:kalima/features/tracking/domain/repositories/track_repository.dart';
import 'package:kalima/features/tracking/domain/track_analyzer.dart';
import 'package:kalima/features/tracking/presentation/cubit/tracking_cubit.dart';
import 'package:kalima/features/tracking/presentation/pages/tracking_page.dart';

class TrailLogApp extends StatelessWidget {
  const TrailLogApp({
    required this.trackRepository,
    required this.locationSource,
    this.trackAnalyzer = const IsolateTrackAnalyzer(),
    super.key,
  });

  final TrackRepository trackRepository;
  final LocationSource locationSource;
  final TrackAnalyzer trackAnalyzer;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: trackRepository),
        RepositoryProvider.value(value: locationSource),
        RepositoryProvider<TrackAnalyzer>.value(value: trackAnalyzer),
      ],
      child: BlocProvider(
        create: (context) => TrackingCubit(
          context.read<TrackRepository>(),
          context.read<LocationSource>(),
        ),
        child: TrackingLifecycleScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'TrailLog',
            theme: createDraculaTheme(),
            home: const TrackingPage(),
          ),
        ),
      ),
    );
  }
}
