import 'feature_geometry.dart';

class GeoJsonFeature {
  final String? id;
  final String type;
  final Map<String, dynamic> properties;
  final FeatureGeometry geometry;

  bool get isPoint => geometry is PointFeatureGeometry;

  bool get isLineString => geometry is LineStringFeatureGeometry;

  bool get isPolygon => geometry is PolygonFeatureGeometry;

  GeoJsonFeature({
    this.id,
    this.type = "Feature",
    this.properties = const {},
    required this.geometry,
  });

  Map<String, dynamic> toJson([bool removeUnnecessaryProperties = false]) {
    final Map<String, dynamic> tempProperties = {
      ...properties,
    };

    if (removeUnnecessaryProperties) {
      tempProperties.remove("feature_type");
    }

    final modified = tempProperties.map(
      (k, v) => MapEntry(
        k,
        bool.tryParse(v.toString().toLowerCase()) ??
            int.tryParse(v.toString()) ??
            double.tryParse(v.toString()) ??
            v,
      ),
    );

    final Map<String, dynamic> json = {
      'type': type,
      'properties': modified,
      'geometry': geometry.toJson(),
    };

    if (id != null) {
      json['id'] = id;
    }

    return json;
  }

  GeoJsonFeature copy({
    String? id,
    String? type,
    Map<String, dynamic>? properties,
    FeatureGeometry? geometry,
  }) {
    return GeoJsonFeature(
      id: id ?? this.id,
      type: type ?? this.type,
      properties: properties ?? Map<String, dynamic>.from(this.properties),
      geometry: geometry ?? this.geometry.copy(),
    );
  }
}
