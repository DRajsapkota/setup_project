import 'package:flutter/material.dart';
import 'package:flutter_project_starter_template/ui/features/map/states/map_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../core/services/location/current_location_provider.dart';
import '../../../../ui/features/map/models/queried_feature.dart';

final mapStateProvider =
    NotifierProvider<MapStateNotifier, MapState>(MapStateNotifier.new);

class MapStateNotifier extends Notifier<MapState> {
  /// MapLibreMap Controller
  ///
  MapLibreMapController? _libreController;

  /// Getter for MapLibreMap Controller
  ///
  MapLibreMapController? get libreController => _libreController;

  @override
  MapState build() => MapState();

  /// Method to handle onMapCreated callback
  ///
  void onMapCreated(
    MapLibreMapController controller, {
    void Function(LatLng? latLng, QueriedFeature? feature)? onFeatureClick,
  }) {
    _libreController = controller;

    // Adding on feature callback
    _libreController?.onFeatureTapped.add(
      (id, point, latLng, layerId) async {
        final feature =
            await NaxaMapUtils.featureFromPoint(_libreController, point);
        onFeatureClick?.call(
          latLng,
          feature != null ? QueriedFeature.fromJson(feature) : null,
        );
      },
    );

    // Notifying widgets to update on fully loaded
    Future.delayed(const Duration(milliseconds: 500), () {
      state = state.copy(fullyLoaded: true);
    });

    // Animate camera to current location
    locateUserCurrentLocation();
  }

  /// Method to handle onStyleLoaded callback
  ///
  void onStyleLoaded() {
    // Add/Apply layers
  }

  /// Method to locate current location
  ///
  Future<void> locateUserCurrentLocation() async {
    final currentLoc = ref.read(currentLocationProvider);
    await NaxaMapUtils.animateCameraToCurrentLocation(
      _libreController,
      fallback: currentLoc != null
          ? LatLng(currentLoc.latitude, currentLoc.longitude)
          : null,
      zoom: 13.0,
    );
  }

  /// Method to zoom in
  ///
  Future<void> zoomIn({
    double by = 1.0,
    Duration? duration,
    Offset? focus,
  }) async {
    NaxaMapUtils.zoomIn(_libreController,
        by: by, duration: duration, focus: focus);
  }

  /// Method to zoom out
  ///
  Future<void> zoomOut({
    double by = 1.0,
    Duration? duration,
    Offset? focus,
  }) async {
    NaxaMapUtils.zoomOut(_libreController,
        by: by, duration: duration, focus: focus);
  }

  /// Method to animate camera to given location
  ///
  void animateTo(LatLng latLng, {double zoom = 15.0}) {
    NaxaMapUtils.animateCameraToLatLng(
      _libreController,
      latLng,
      zoom: zoom,
    );
  }
}
