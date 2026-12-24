import 'package:flutter/foundation.dart';
import 'package:kalima/features/tracking/data/location/channel_location_source.dart';
import 'package:kalima/features/tracking/data/location/demo_location_source.dart';
import 'package:kalima/features/tracking/data/location/geolocator_location_source.dart';
import 'package:kalima/features/tracking/domain/location/location_source.dart';

LocationSource createDefaultLocationSource() {
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
      return ChannelLocationSource();
    case TargetPlatform.iOS:
      return GeolocatorLocationSource();
    default:
      return DemoLocationSource();
  }
}
