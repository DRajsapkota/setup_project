import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../core/services/location/current_location_provider.dart';
import '../../../../core/services/location/location_service_status_provider.dart';
import '../../../../utils/logger.dart';
import '../../map/models/queried_feature.dart';
import '../enums/feature_geometry_type.dart';
import '../models/feature_geometry.dart';
import '../models/geojson_feature.dart';
import '../states/geojson_creator_state.dart';

final geoJsonCreatorStateProvider = NotifierProvider.autoDispose<
    GeoJsonCreatorStateNotifier, GeoJsonCreatorState>(
  GeoJsonCreatorStateNotifier.new,
);

/// GeoJsonCreatorStateNotifier
///
class GeoJsonCreatorStateNotifier extends Notifier<GeoJsonCreatorState> {
  /// MapLibreMap Controller
  ///
  MapLibreMapController? _libreController;

  @override
  GeoJsonCreatorState build() => GeoJsonCreatorState();

  /// Source and Layers Id
  ///
  final _sourceId = 'created-geojson-id';
  final _circleLayerId = 'circle-geojson-id-layer';
  final _fillLayerId = 'fill-geojson-id-layer';
  final _lineLayerId = 'line-geojson-id-layer';

  /// Color for the annotations
  ///
  final _color = Colors.deepPurple.toHexStringRGB();

  /// Method to handle onMapCreated callback
  ///
  void onMapCreated(
    MapLibreMapController controller, {
    void Function(LatLng? latLng, QueriedFeature? feature)? onFeatureClick,
  }) {
    _libreController = controller;

    if (onFeatureClick != null) {
      // _libreController?.onFeatureTapped.add(
      //   (id, point, latLng, layerId) async {
      //     final feature = await NaxaMapUtils.featureFromPoint(
      //       _libreController,
      //       point,
      //       layerIds: [layerId],
      //     );
      //
      //     final queried =
      //         feature != null ? QueriedFeature.fromJson(feature) : null;
      //
      //     onFeatureClick.call(
      //       latLng,
      //       queried,
      //     );
      //   },
      // );

      _libreController?.onCircleTapped.add(
        (circle) {
          final queried = circle.data != null
              ? QueriedFeature.fromJson(
                  circle.data!.map(
                    (k, v) => MapEntry(k.toString(), v),
                  ),
                )
              : null;

          if (queried != null) {
            onFeatureClick.call(
              circle.options.geometry,
              queried,
            );
          }
        },
      );

      _libreController?.onLineTapped.add(
        (line) {
          final queried = line.data != null
              ? QueriedFeature.fromJson(
                  line.data!.map(
                    (k, v) => MapEntry(k.toString(), v),
                  ),
                )
              : null;

          if (queried != null) {
            onFeatureClick.call(
              line.options.geometry?.firstOrNull,
              queried,
            );
          }
        },
      );

      _libreController?.onFillTapped.add(
        (fill) {
          final queried = fill.data != null
              ? QueriedFeature.fromJson(
                  fill.data!.map(
                    (k, v) => MapEntry(k.toString(), v),
                  ),
                )
              : null;

          if (queried != null) {
            onFeatureClick.call(
              fill.options.geometry?.firstOrNull?.firstOrNull,
              queried,
            );
          }
        },
      );
    }

    Future.delayed(const Duration(milliseconds: 750), () {
      if (ref.mounted) state = state.copy(isMapReady: true);
    });
  }

  /// Method to handle onStyleLoaded callback
  ///
  Future<void> onStyleLoaded() async {
    await Future.delayed(
      const Duration(milliseconds: 750),
      () async {
        // If drawing data is not empty then animate to drawing area
        if (state.bbox != null) {
          await animateToDrawingArea();
          // await addGeoJson();
          await addAnnotations();
        }
      },
    );
  }

  /// Method to animate camera to drawing area
  ///
  Future<void> animateToDrawingArea() async {
    final bbox = state.bbox;
    if (bbox == null) return;
    await animateToBBox(bbox);
  }

  /// Method to listen on map click callback
  ///
  void onMapClick(Point<double> point, LatLng latLng) {
    _handleOnMapClick(latLng);
  }

  /// Optimized method to handle map clicks for drawing geometries
  ///
  void _handleOnMapClick(LatLng latLng) {
    final geometryType = state.activeDrawableGeometryType;

    switch (geometryType) {
      case FeatureGeometryType.point:
        _handlePointCreation(latLng);
        break;
      case FeatureGeometryType.lineString:
        _handleLineStringCreationOrExtension(latLng);
        break;
      case FeatureGeometryType.polygon:
        _handlePolygonCreationOrExtension(latLng);
        break;
    }
  }

  /// Method to handle on feature type selection
  ///
  void onFeatureTypeSelected(FeatureGeometryType type) {
    cancelCurrentGeometry();
    state = state.copy(activeDrawableGeometryType: type);
  }

  /// Handle point geometry creation
  ///
  void _handlePointCreation(LatLng latLng) {
    final feature = GeoJsonFeature(
      id: _generateFeatureId(),
      geometry: PointFeatureGeometry(coordinates: latLng),
      properties: {
        "feature_type": "point",
      },
    );

    _addFeatureAndUpdate(feature);
  }

  /// Handle line string geometry creation/extension
  ///
  void _handleLineStringCreationOrExtension(LatLng latLng) {
    if (_canExtendExistingGeometry<LineStringFeatureGeometry>()) {
      _extendLineString(latLng);
    } else {
      _createNewLineString(latLng);
    }
  }

  /// Handle polygon geometry creation/extension
  ///
  void _handlePolygonCreationOrExtension(LatLng latLng) {
    if (_canExtendExistingGeometry<PolygonFeatureGeometry>()) {
      _extendPolygon(latLng);
    } else {
      _createNewPolygon(latLng);
    }
  }

  /// Check if we can extend an existing geometry of type T
  ///
  bool _canExtendExistingGeometry<T extends FeatureGeometry>() {
    if (state.features.isEmpty) return false;

    final lastFeature = state.features.last;
    return lastFeature.geometry is T && state.isUnclosedPolylineOrPolygon;
  }

  /// Extend existing line string with new coordinate
  ///
  void _extendLineString(LatLng latLng) {
    final lastFeature = state.features.last;
    final geometry = lastFeature.geometry as LineStringFeatureGeometry;

    final updatedCoordinates = {...geometry.coordinates, latLng};
    final updatedFeature = lastFeature.copy(
      geometry:
          LineStringFeatureGeometry(coordinates: updatedCoordinates.toList()),
    );

    _replaceLastFeatureAndUpdate(updatedFeature);
  }

  /// Create new line string geometry
  ///
  void _createNewLineString(LatLng latLng) {
    state = state.copy(
      isUnclosedPolylineOrPolygon: true,
    );

    final feature = GeoJsonFeature(
      id: _generateFeatureId(),
      geometry: LineStringFeatureGeometry(
        coordinates: [latLng],
      ),
      properties: {
        "feature_type": "lineString",
      },
    );

    _addFeatureAndUpdate(feature);
  }

  /// Extend existing polygon with new coordinate
  ///
  void _extendPolygon(LatLng latLng) {
    final lastFeature = state.features.last;
    final geometry = lastFeature.geometry as PolygonFeatureGeometry;

    // Get the outer ring (first coordinate array)
    final outerRing = geometry.coordinates.firstOrNull;
    final updatedOuterRing = [...?outerRing?.toSet(), latLng];

    final updatedFeature = lastFeature.copy(
      geometry: PolygonFeatureGeometry(coordinates: [updatedOuterRing]),
    );

    _replaceLastFeatureAndUpdate(updatedFeature);
  }

  /// Create new polygon geometry
  ///
  void _createNewPolygon(LatLng latLng) {
    state = state.copy(
      isUnclosedPolylineOrPolygon: true,
    );

    final feature = GeoJsonFeature(
      id: _generateFeatureId(),
      geometry: PolygonFeatureGeometry(
        coordinates: [
          [latLng]
        ],
      ),
      properties: {
        "feature_type": "polygon",
      },
    );

    _addFeatureAndUpdate(feature);
  }

  /// Generate unique feature ID
  ///
  String _generateFeatureId() => (state.features.length + 1).toString();

  /// Add new feature to the list and update state
  ///
  void _addFeatureAndUpdate(GeoJsonFeature feature) {
    final updatedFeatures = [...state.features, feature];
    _updateStateAndGeoJson(updatedFeatures);
  }

  /// Replace the last feature and update state
  ///
  void _replaceLastFeatureAndUpdate(GeoJsonFeature feature) {
    final updatedFeatures = [
      ...state.features.sublist(0, state.features.length - 1),
      feature,
    ];
    _updateStateAndGeoJson(updatedFeatures);
  }

  /// Update state and refresh GeoJSON
  ///
  void _updateStateAndGeoJson(List<GeoJsonFeature> features) {
    state = state.copy(features: features);
    // addGeoJson();
    addAnnotations();
  }

  /// Cancel the current unclosed geometry being drawn
  /// This removes the incomplete geometry and resets the drawing state
  ///
  void cancelCurrentGeometry() {
    if (!state.isUnclosedPolylineOrPolygon || state.features.isEmpty) {
      return;
    }

    final lastFeature = state.features.last;

    // Only cancel if the last feature is actually incomplete
    if (_isIncompleteGeometry(lastFeature)) {
      final updatedFeatures =
          state.features.sublist(0, state.features.length - 1);
      state = state.copy(
        features: updatedFeatures,
        isUnclosedPolylineOrPolygon: false,
      );
      // addGeoJson();
      addAnnotations();
      return;
    }

    state = state.copy(
      isUnclosedPolylineOrPolygon: false,
    );
  }

  /// Check if a geometry is incomplete (should be removed when canceling)
  bool _isIncompleteGeometry(GeoJsonFeature feature) {
    if (feature.isLineString) {
      final geometry = feature.geometry as LineStringFeatureGeometry;
      return geometry.coordinates.length < 2;
    }

    if (feature.isPolygon) {
      final geometry = feature.geometry as PolygonFeatureGeometry;
      final outerRing = geometry.coordinates.firstOrNull ?? <LatLng>[];
      return outerRing.length < 3;
    }

    return false;
  }

  /// Close polygon by ensuring first and last coordinates match
  void _closePolygon() {
    final lastFeature = state.features.last;
    final geometry = lastFeature.geometry as PolygonFeatureGeometry;
    final outerRing = geometry.coordinates.firstOrNull ?? <LatLng>[];

    // Only close if we have at least 3 points and it's not already closed
    if (outerRing.length >= 3 && outerRing.first != outerRing.last) {
      final closedRing = [...outerRing, outerRing.first];
      final closedFeature = lastFeature.copy(
        geometry: PolygonFeatureGeometry(coordinates: [closedRing]),
      );

      final updatedFeatures = [
        ...state.features.sublist(0, state.features.length - 1),
        closedFeature,
      ];

      state = state.copy(features: updatedFeatures);
    }
  }

  /// Force finish the current geometry if it has minimum required points
  /// For lines: minimum 2 points, for polygons: minimum 3 points
  void finishLineOrPolygonDrawing() {
    if (!state.isUnclosedPolylineOrPolygon || state.features.isEmpty) {
      return;
    }

    final lastFeature = state.features.last;

    if (lastFeature.isLineString) {
      final geometry = lastFeature.geometry as LineStringFeatureGeometry;
      if (geometry.coordinates.length >= 2) {
        state = state.copy(isUnclosedPolylineOrPolygon: false);
        // addGeoJson();
        addAnnotations();
      }
    } else if (lastFeature.isPolygon) {
      final geometry = lastFeature.geometry as PolygonFeatureGeometry;
      final outerRing = geometry.coordinates.firstOrNull ?? <LatLng>[];
      if (outerRing.length >= 3) {
        _closePolygon();
        state = state.copy(isUnclosedPolylineOrPolygon: false);
        // addGeoJson();
        addAnnotations();
      }
    }
  }

  /// Method to add geo-json to the map
  ///
  Future<void> addGeoJson() async {
    try {
      await removeGeoJson();

      await NaxaMapUtils.addSourceWithLayers(
        _libreController,
        sourceId: _sourceId,
        properties: GeojsonSourceProperties(
          data: state.rawGeoJson,
        ),
        layers: [
          NaxaLayer(
            layerId: _circleLayerId,
            properties: CircleLayerProperties(
              circleRadius: [
                'case',
                [
                  'any',
                  [
                    '==',
                    ['get', 'feature_type'],
                    'lineString'
                  ],
                  [
                    '==',
                    ['get', 'feature_type'],
                    'polygon'
                  ]
                ],
                3.0,
                9.0
              ],
              circleOpacity: 0.0,
              circleStrokeColor: _color,
              circleStrokeWidth: 2.0,
            ),
          ),
          NaxaLayer(
            layerId: _fillLayerId,
            properties: FillLayerProperties(
              fillColor: _color,
              fillOpacity: 0.1,
              fillOutlineColor: _color,
            ),
            filter: [
              '==',
              ['get', 'feature_type'],
              'polygon'
            ],
          ),
          NaxaLayer(
            layerId: _lineLayerId,
            properties: LineLayerProperties(
              lineColor: _color,
              lineWidth: 1.0,
            ),
            filter: [
              '==',
              ['get', 'feature_type'],
              'lineString'
            ],
          ),
        ],
      );
    } catch (e) {
      Logger.logError(e);
    }
  }

  /// Method to remove geo-json source and layers
  ///
  Future<void> removeGeoJson() async {
    try {
      await NaxaMapUtils.removeLayers(
        _libreController,
        [
          _circleLayerId,
          _fillLayerId,
          _lineLayerId,
        ],
      );

      await NaxaMapUtils.removeSource(
        _libreController,
        _sourceId,
      );
    } catch (e) {
      Logger.logError(e);
    }
  }

  /// Method to add annotations
  ///
  Future<void> addAnnotations() async {
    await addCircles();
    await addPolygons();
    await addPolylines();
  }

  /// Method to app circle annotation to the map
  ///
  Future<void> addCircles() async {
    await _libreController?.clearCircles();
    await _libreController?.addCircles(
      state.pointFeatures
          .map(
            (p) => CircleOptions(
              circleRadius: 9.0,
              circleOpacity: 0.0,
              circleStrokeColor: _color,
              circleStrokeWidth: 2.0,
              geometry: (p.geometry as PointFeatureGeometry).coordinates,
              draggable: false,
            ),
          )
          .toList(),
      state.pointFeatures.map((p) => p.toJson()).toList(),
    );

    await _libreController?.addCircles(
      state.linePoints
          .map(
            (p) => CircleOptions(
              circleRadius: 3.0,
              circleOpacity: 0.0,
              circleStrokeColor: _color,
              circleStrokeWidth: 2.0,
              geometry: p,
              draggable: false,
            ),
          )
          .toList(),
    );

    await _libreController?.addCircles(
      state.polygonPoints
          .map(
            (p) => CircleOptions(
              circleRadius: 3.0,
              circleOpacity: 0.0,
              circleStrokeColor: _color,
              circleStrokeWidth: 2.0,
              geometry: p,
              draggable: false,
            ),
          )
          .toList(),
    );
  }

  /// Method to app polygon annotation to the map
  ///
  Future<void> addPolygons() async {
    await _libreController?.clearFills();
    await _libreController?.addFills(
      state.polygonFeatures
          .map(
            (polygon) => FillOptions(
              fillColor: _color,
              fillOpacity: 0.3,
              fillOutlineColor: _color,
              geometry:
                  (polygon.geometry as PolygonFeatureGeometry).coordinates,
              draggable: false,
            ),
          )
          .toList(),
      state.polygonFeatures.map((p) => p.toJson()).toList(),
    );
  }

  /// Method to app lines annotation to the map
  ///
  Future<void> addPolylines() async {
    await _libreController?.clearLines();
    await _libreController?.addLines(
      state.lineFeatures
          .map(
            (line) => LineOptions(
              lineColor: _color,
              geometry:
                  (line.geometry as LineStringFeatureGeometry).coordinates,
              draggable: false,
            ),
          )
          .toList(),
      state.lineFeatures.map((p) => p.toJson()).toList(),
    );
  }

  /// Method to handle undo
  ///
  void undo() {
    if (state.features.isEmpty) return;
    state = state.copy(
      features: state.features.sublist(0, state.features.length - 1),
    );
    addAnnotations();
  }

  /// Method to add new properties to the feature
  ///
  void addProperties(dynamic id, Map<String, dynamic> properties) {
    final feature = state.features.where((f) => f.id == id).firstOrNull;
    if (feature == null) return;

    final featureIndex = state.features.indexWhere((f) => f.id == id);

    final updatedFeature = feature.copy(
      properties: {
        ...feature.properties,
        ...properties,
      },
    );

    final temp = [...state.features];

    temp.removeAt(featureIndex);
    temp.insert(featureIndex, updatedFeature);

    state = state.copy(features: temp);
    addAnnotations();
  }

  /// Method to locate current location
  ///
  Future<void> locateUserCurrentLocation() async {
    try {
      if (ref.read(locationServiceStatusStateProvider)) {
        final currentLoc = ref.read(currentLocationProvider);
        await NaxaMapUtils.animateCameraToCurrentLocation(
          _libreController,
          fallback: currentLoc != null
              ? LatLng(currentLoc.latitude, currentLoc.longitude)
              : null,
          zoom: 18.0,
        );
      }
    } catch (e) {
      Logger.logError(e);
    }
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
  Future<void> animateTo(
    LatLng latLng, {
    double zoom = 15.0,
    double? bearing,
    double? tilt,
  }) async {
    if (bearing != null) {
      await _libreController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: latLng,
            zoom: zoom,
            bearing: bearing,
            tilt: tilt ?? 0.0,
          ),
        ),
      );

      return;
    }

    await NaxaMapUtils.animateCameraToLatLng(
      _libreController,
      latLng,
      zoom: zoom,
    );
  }

  /// Method to animate camera to given bounding box
  ///
  Future<void> animateToBBox(
    List<double> bbox, {
    EdgeInsets padding = const EdgeInsets.all(50),
  }) async {
    await NaxaMapUtils.animateCameraToBoundingBox(
      _libreController,
      bbox,
      left: padding.left,
      right: padding.right,
      top: padding.top,
      bottom: padding.bottom,
    );
  }
}
