import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'location_coordinate.dart';
import 'location_service.dart';
import 'location_service_provider.dart';
import 'package:location/location.dart';

final currentLocationProvider =
    NotifierProvider<CurrentLocationStateNotifier, LocationCoordinate?>(
        CurrentLocationStateNotifier.new);

/// CurrentLocationStateNotifier
///
class CurrentLocationStateNotifier extends Notifier<LocationCoordinate?> {
  /// Location Handler
  ///
  late final LocationService _service;

  /// Location Stream
  ///
  late StreamSubscription<LocationData> _locationSubscription;

  /// Initialization status
  ///
  bool _alreadySubscribed = false;

  @override
  LocationCoordinate? build() {
    _service = ref.read(locationServiceProvider);
    return null;
  }

  /// Method to subscribe location update
  ///
  void subscribeLocationUpdate() {
    if (_alreadySubscribed) return;

    _locationSubscription =
        _service.locationStream.listen(_updateCurrentLocation);

    _alreadySubscribed = true;

    _service.getCurrentLocation().then((l) {
      if (l != null) {
        _updateCurrentLocation(l);
      }
    });
  }

  /// Function to update Location
  ///
  void _updateCurrentLocation(LocationData location) {
    final latLng = _fromLocationData(location);

    if (latLng != null) state = latLng;
  }

  /// Method to get LatLng from the LocationData
  ///
  LocationCoordinate? _fromLocationData(LocationData location) {
    if (location.latitude != null && location.longitude != null) {
      return LocationCoordinate(
        location.latitude!,
        location.longitude!,
        accuracy: location.accuracy,
        altitude: location.altitude,
        speed: location.speed,
      );
    }

    return null;
  }
}
