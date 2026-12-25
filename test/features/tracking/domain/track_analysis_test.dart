import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/features/tracking/data/isolate_track_analyzer.dart';
import 'package:kalima/features/tracking/domain/entities/track_point.dart';
import 'package:kalima/features/tracking/domain/track_analysis.dart';

void main() {
  final points = [
    TrackPoint(
      latitude: 55.751244,
      longitude: 37.618423,
      recordedAt: DateTime.utc(2026, 1, 1, 12),
    ),
    TrackPoint(
      latitude: 55.752244,
      longitude: 37.618423,
      recordedAt: DateTime.utc(2026, 1, 1, 12, 1),
    ),
  ];

  test('считает дистанцию и собирает GPX', () {
    final analysis = analyzeTrack(points);

    expect(analysis.stats.pointCount, 2);
    expect(analysis.stats.distanceMeters, greaterThan(100));
    expect(analysis.gpx, contains('<trkpt lat="55.751244" lon="37.618423">'));
    expect(analysis.gpx, contains('<time>2026-01-01T12:00:00.000Z</time>'));
  });

  test('прореживает длинный трек для preview', () {
    final longTrack = [
      for (var i = 0; i < 1000; i++)
        TrackPoint(
          latitude: 55.75 + i * 0.00001,
          longitude: 37.61,
          recordedAt: DateTime.utc(2026, 1, 1, 12, 0, i),
        ),
    ];

    final preview = downsampleTrack(longTrack);

    expect(preview.length, lessThanOrEqualTo(previewPointLimit));
    expect(preview.first.latitude, longTrack.first.latitude);
    expect(preview.last.latitude, longTrack.last.latitude);
  });

  test('длинный трек анализируется через isolate', () async {
    final longTrack = [
      for (var i = 0; i < 40; i++)
        TrackPoint(
          latitude: 55.75 + i * 0.0001,
          longitude: 37.61 + i * 0.0001,
          recordedAt: DateTime.utc(2026, 1, 1, 12, 0, i),
        ),
    ];

    final analysis = await const IsolateTrackAnalyzer().analyze(longTrack);

    expect(analysis.stats.pointCount, 40);
    expect(analysis.stats.distanceMeters, greaterThan(0));
    expect(analysis.gpx, contains('<gpx'));
  });
}
