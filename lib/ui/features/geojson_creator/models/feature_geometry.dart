import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../enums/feature_geometry_type.dart';

abstract class FeatureGeometry<T> {
  final FeatureGeometryType type;
  final T coordinates;
  final List<double>? bbox;

  FeatureGeometry({
    required this.type,
    required this.coordinates,
    this.bbox,
  });

  Map<String, dynamic> toJson();

  FeatureGeometry<T> copy({
    FeatureGeometryType? type,
    T? coordinates,
    List<double>? bbox,
  });
}

/// Point feature coordinates.
///
class PointFeatureGeometry extends FeatureGeometry<LatLng> {
  PointFeatureGeometry({
    super.type = FeatureGeometryType.point,
    required super.coordinates,
    super.bbox,
  });

  @override
  FeatureGeometry<LatLng> copy({
    FeatureGeometryType? type,
    LatLng? coordinates,
    List<double>? bbox,
  }) {
    return PointFeatureGeometry(
      type: type ?? this.type,
      coordinates: coordinates ?? this.coordinates,
      bbox: bbox ?? (this.bbox != null ? List<double>.from(this.bbox!) : null),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = {
      'type': type.label,
      'coordinates': [coordinates.longitude, coordinates.latitude],
    };

    if (bbox != null) {
      json['bbox'] = bbox;
    }

    return json;
  }
}

/// LineString feature coordinates.
///
class LineStringFeatureGeometry extends FeatureGeometry<List<LatLng>> {
  LineStringFeatureGeometry({
    super.type = FeatureGeometryType.lineString,
    required super.coordinates,
    super.bbox,
  });

  @override
  FeatureGeometry<List<LatLng>> copy({
    FeatureGeometryType? type,
    List<LatLng>? coordinates,
    List<double>? bbox,
  }) {
    return LineStringFeatureGeometry(
      type: type ?? this.type,
      coordinates: coordinates ?? this.coordinates,
      bbox: bbox ?? (this.bbox != null ? List<double>.from(this.bbox!) : null),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = {
      'type': type.label,
      'coordinates': coordinates
          .map((point) => [point.longitude, point.latitude])
          .toList(),
    };

    if (bbox != null) {
      json['bbox'] = bbox;
    }

    return json;
  }
}

/// Polygon feature coordinates.
///
class PolygonFeatureGeometry extends FeatureGeometry<List<List<LatLng>>> {
  PolygonFeatureGeometry({
    super.type = FeatureGeometryType.polygon,
    required super.coordinates,
    super.bbox,
  });

  @override
  FeatureGeometry<List<List<LatLng>>> copy({
    FeatureGeometryType? type,
    List<List<LatLng>>? coordinates,
    List<double>? bbox,
  }) {
    return PolygonFeatureGeometry(
      type: type ?? this.type,
      coordinates: coordinates ?? this.coordinates,
      bbox: bbox ?? (this.bbox != null ? List<double>.from(this.bbox!) : null),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    final coord = [...coordinates];

    if (coord.isNotEmpty &&
        coord.first.length > 2 &&
        coord.first.first != coord.first.last) {
      coord.first.add(coord.first.first);
    }

    final Map<String, dynamic> json = {
      'type': type.label,
      'coordinates': coord
          .map((ring) =>
              ring.map((point) => [point.longitude, point.latitude]).toList())
          .toList(),
    };

    if (bbox != null) {
      json['bbox'] = bbox;
    }

    return json;
  }
}
