import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../core/services/location/current_location_provider.dart';
import '../models/queried_feature.dart';
import '../states/draw_to_find_feature_map_state.dart';

final drawToFindFeaturesOnMapStateProvider = NotifierProvider.autoDispose<
    DrawToFindFeaturesOnMapStateNotifier, DrawToFindFeatureMapState>(
  DrawToFindFeaturesOnMapStateNotifier.new,
);

class DrawToFindFeaturesOnMapStateNotifier
    extends Notifier<DrawToFindFeatureMapState> {
  /// MapLibreMap Controller
  ///
  MapLibreMapController? _libreController;

  /// Getter for MapLibreMap Controller
  ///
  MapLibreMapController? get libreController => _libreController;

  @override
  DrawToFindFeatureMapState build() => DrawToFindFeatureMapState();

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
      if (ref.mounted) state = state.copy(fullyLoaded: true);
    });

    // Animate camera to current location
    locateUserCurrentLocation();
  }

  /// Method to handle onStyleLoaded callback
  ///
  void onStyleLoaded() {
    // Add/Apply layers
    _addGeoJsonSourceAndLayers();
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

  /// Method to add geo json source and layers
  ///
  Future<void> _addGeoJsonSourceAndLayers() async {
    await NaxaMapUtils.removeLayer(libreController, "circleLayerId");
    await NaxaMapUtils.removeSource(libreController, "sourceId");

    await NaxaMapUtils.addSourceWithLayers<GeojsonSourceProperties>(
      libreController,
      sourceId: "sourceId",
      properties: GeojsonSourceProperties(
        data: {
          "type": "FeatureCollection",
          "features": [
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.9619228215688, 27.858306437015656]
              },
              "id": "1"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.90750411203067, 27.65458553471042]
              },
              "id": "2"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.20780423040861, 27.504399993681233]
              },
              "id": "3"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.91691895895622, 27.308396036850368]
              },
              "id": "4"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.6511728274615, 27.53314888006095]
              },
              "id": "5"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.03203115449548, 27.6999877771715]
              },
              "id": "6"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.99330416382224, 27.521052106576576]
              },
              "id": "7"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.70245359344597, 27.677797959722426]
              },
              "id": "8"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.8719497974198, 27.77134441144939]
              },
              "id": "9"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.9420244350847, 27.72875311274693]
              },
              "id": "10"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.79870248371986, 28.172358707053732]
              },
              "id": "11"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.33022842101605, 28.239690586706843]
              },
              "id": "12"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.40657892480584, 27.985877936010425]
              },
              "id": "13"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.97761349270922, 28.12992531849312]
              },
              "id": "14"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.5185532710891, 27.68885951344157]
              },
              "id": "15"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [85.23394482966592, 27.84441613999553]
              },
              "id": "16"
            },
            {
              "type": "Feature",
              "properties": {},
              "geometry": {
                "type": "Point",
                "coordinates": [84.66372556552574, 27.943370856450287]
              },
              "id": "17"
            }
          ]
        },
      ),
      layers: [
        NaxaLayer(
          layerId: "circleLayerId",
          properties: CircleLayerProperties(
            circleColor: '#FF833D',
            circleRadius: 10,
            circleStrokeColor: 'white',
            circleStrokeWidth: 2.0,
          ),
        ),
      ],
    );
  }
}
