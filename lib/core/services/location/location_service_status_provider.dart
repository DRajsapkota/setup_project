import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'location_service_provider.dart';

final locationServiceStatusStateProvider =
    NotifierProvider<LocationServiceStatusStateNotifier, bool>(
  LocationServiceStatusStateNotifier.new,
);

class LocationServiceStatusStateNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  /// Method to check device location service
  ///
  Future<void> checkLocationServiceStatus({
    void Function(bool)? onCompleted,
  }) async {
    final locationService = ref.read(locationServiceProvider);
    final enabled = await locationService.isLocationEnabled();

    if (enabled) {
      final hasPermission = await locationService.hasPermission();

      if (ref.mounted) state = hasPermission;
      onCompleted?.call(state);
      return;
    }

    if (ref.mounted) state = enabled;
    onCompleted?.call(enabled);
  }
}
