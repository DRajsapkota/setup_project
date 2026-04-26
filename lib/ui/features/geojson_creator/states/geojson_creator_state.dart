import 'dart:convert';

import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../enums/feature_geometry_type.dart';
import '../models/feature_geometry.dart';
import '../models/geojson_feature.dart';

class GeoJsonCreatorState {
  final bool isMapReady;

  final FeatureGeometryType activeDrawableGeometryType;

  // Flag to store the status of the line or polygon drawing
  final bool isUnclosedPolylineOrPolygon;

  final List<GeoJsonFeature> features;

  // Point features and Points
  List<GeoJsonFeature> get pointFeatures =>
      features.where((f) => f.isPoint).toList();

  List<LatLng> get points => pointFeatures
      .map((f) => (f.geometry as PointFeatureGeometry).coordinates)
      .toList();

  //----------------------------------------------

  // LineString features, LineString Points and LineString
  List<GeoJsonFeature> get lineFeatures =>
      features.where((f) => f.isLineString).toList();

  List<List<LatLng>> get lines => lineFeatures
      .map((f) => (f.geometry as LineStringFeatureGeometry).coordinates)
      .toList();

  List<LatLng> get linePoints => lines.expand((e) => e).toSet().toList();

  //----------------------------------------------

  // Polygon features, Polygon Points and Polygons
  List<GeoJsonFeature> get polygonFeatures =>
      features.where((f) => f.isPolygon).toList();

  List<List<List<LatLng>>> get polygons => polygonFeatures
      .map((f) => (f.geometry as PolygonFeatureGeometry).coordinates)
      .toList();

  List<LatLng> get polygonPoints =>
      polygons.expand((e) => e.expand((l) => l)).toSet().toList();

  //----------------------------------------------

  Map<String, dynamic> get rawGeoJson => {
        "type": "FeatureCollection",
        "features": features.map((f) => f.toJson(false)).toList(),
      };

  Map<String, dynamic> get geoJson => {
        "type": "FeatureCollection",
        "features": features.map((f) => f.toJson(true)).toList(),
      };

  String get geoJsonString => JsonEncoder.withIndent('  ').convert(geoJson);

  // Undo
  bool get isUndoAvailable => features.isNotEmpty;

  GeoJsonCreatorState({
    this.isMapReady = false,
    this.activeDrawableGeometryType = FeatureGeometryType.point,
    this.isUnclosedPolylineOrPolygon = false,
    this.features = const [],
  });

  GeoJsonCreatorState copy({
    bool? isMapReady,
    FeatureGeometryType? activeDrawableGeometryType,
    bool? isUnclosedPolylineOrPolygon,
    List<GeoJsonFeature>? features,
  }) =>
      GeoJsonCreatorState(
        isMapReady: isMapReady ?? this.isMapReady,
        features: features ?? this.features,
        isUnclosedPolylineOrPolygon:
            isUnclosedPolylineOrPolygon ?? this.isUnclosedPolylineOrPolygon,
        activeDrawableGeometryType:
            activeDrawableGeometryType ?? this.activeDrawableGeometryType,
      );

  /// Returns the bounding box of the points
  ///
  List<double>? get bbox {
    if (points.isEmpty && lines.isEmpty && polygons.isEmpty) {
      return null;
    }

    final lst = [...points, ...linePoints, ...polygonPoints];

    double minLon = lst.first.longitude;
    double maxLon = lst.first.longitude;
    double minLat = lst.first.latitude;
    double maxLat = lst.first.latitude;

    for (var coord in points) {
      double lon = coord.longitude;
      double lat = coord.latitude;

      if (lon < minLon) minLon = lon;
      if (lon > maxLon) maxLon = lon;
      if (lat < minLat) minLat = lat;
      if (lat > maxLat) maxLat = lat;
    }

    return [minLon, minLat, maxLon, maxLat];
  }
}
