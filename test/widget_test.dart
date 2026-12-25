import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/app/trail_log_app.dart';
import 'package:kalima/core/database/app_database.dart';
import 'package:kalima/features/tracking/data/repositories/track_repository_impl.dart';
import 'package:kalima/features/tracking/presentation/widgets/track_map.dart';

import 'support/fake_location_source.dart';

void main() {
  testWidgets('показывает Demo-источник после загрузки', (tester) async {
    TrackMap.loadNetworkTiles = false;
    addTearDown(() => TrackMap.loadNetworkTiles = true);

    final database = AppDatabase(NativeDatabase.memory());
    final locationSource = FakeLocationSource();
    addTearDown(database.close);
    addTearDown(locationSource.dispose);

    await tester.pumpWidget(
      TrailLogApp(
        trackRepository: TrackRepositoryImpl(database),
        locationSource: locationSource,
      ),
    );

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Demo').evaluate().isNotEmpty &&
          find.text('Готов к новой записи').evaluate().isNotEmpty) {
        break;
      }
    }

    expect(find.text('Demo'), findsOneWidget);
    expect(find.text('Готов к новой записи'), findsOneWidget);
    expect(find.byKey(const Key('recordButton')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
