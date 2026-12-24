import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/features/tracking/data/location/channel_location_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methods = MethodChannel('kalima/tracking');
  const events = EventChannel('kalima/tracking_points');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methods, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(events, null);
  });

  test('сначала отдаёт drain очереди, затем живые точки', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methods, (call) async {
          switch (call.method) {
            case 'start':
            case 'stop':
              return null;
            case 'drainPendingPoints':
              return [
                {'latitude': 55.75, 'longitude': 37.61, 'recordedAt': 1},
              ];
            default:
              return null;
          }
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          events,
          MockStreamHandler.inline(
            onListen: (arguments, sink) {
              sink.success({
                'latitude': 55.76,
                'longitude': 37.62,
                'recordedAt': 2,
              });
            },
          ),
        );

    final source = ChannelLocationSource(methods: methods, events: events);
    final points = await source.watchPositions().take(2).toList();

    expect(points, hasLength(2));
    expect(points.first.latitude, 55.75);
    expect(points.last.latitude, 55.76);
    expect(source.continuesInBackground, isTrue);
  });
}
