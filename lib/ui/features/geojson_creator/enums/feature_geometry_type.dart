enum FeatureGeometryType {
  point("Point"),
  lineString("LineString"),
  polygon("Polygon");

  final String label;

  const FeatureGeometryType(this.label);
}
