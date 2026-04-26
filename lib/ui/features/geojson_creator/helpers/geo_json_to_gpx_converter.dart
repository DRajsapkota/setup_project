import 'dart:convert';
import 'dart:io';

import 'package:flutter_project_starter_template/utils/logger.dart';

class GeoJsonToGpxConverter {
  /// Converts a GeoJSON string to GPX format
  ///
  static String convertGeoJsonToGpx(String geoJsonString) {
    try {
      final Map<String, dynamic> geoJson = json.decode(geoJsonString);
      return _buildGpxFromGeoJson(geoJson);
    } catch (e) {
      throw Exception('Error parsing GeoJSON: $e');
    }
  }

  /// Converts a GeoJSON file to GPX file
  ///
  static Future<void> convertFile(String inputPath, String outputPath) async {
    try {
      final File inputFile = File(inputPath);
      if (!await inputFile.exists()) {
        throw Exception('Input file does not exist: $inputPath');
      }

      final String geoJsonContent = await inputFile.readAsString();
      final String gpxContent = convertGeoJsonToGpx(geoJsonContent);

      final File outputFile = File(outputPath);
      await outputFile.writeAsString(gpxContent);
      Logger.logMessage('Successfully converted $inputPath to $outputPath');
    } catch (e) {
      throw Exception('Error converting file: $e');
    }
  }

  static String _buildGpxFromGeoJson(Map<String, dynamic> geoJson) {
    final StringBuffer gpx = StringBuffer();

    // GPX header
    gpx.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    gpx.writeln('<gpx version="1.1" creator="GeoJSON to GPX Converter"');
    gpx.writeln('     xmlns="http://www.topografix.com/GPX/1/1"');
    gpx.writeln('     xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"');
    gpx.writeln(
        '     xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">');

    // Metadata
    gpx.writeln('  <metadata>');
    gpx.writeln('    <name>Converted from GeoJSON</name>');
    gpx.writeln('    <time>${DateTime.now().toIso8601String()}</time>');
    gpx.writeln('  </metadata>');

    // Process features
    if (geoJson['type'] == 'FeatureCollection') {
      final List<dynamic> features = geoJson['features'] ?? [];
      for (final feature in features) {
        _processFeature(gpx, feature);
      }
    } else if (geoJson['type'] == 'Feature') {
      _processFeature(gpx, geoJson);
    } else {
      // Handle direct geometry
      _processGeometry(gpx, geoJson, {});
    }

    // GPX footer
    gpx.writeln('</gpx>');

    return gpx.toString();
  }

  static void _processFeature(StringBuffer gpx, Map<String, dynamic> feature) {
    final Map<String, dynamic> geometry = feature['geometry'] ?? {};
    final Map<String, dynamic> properties = feature['properties'] ?? {};

    _processGeometry(gpx, geometry, properties);
  }

  static void _processGeometry(StringBuffer gpx, Map<String, dynamic> geometry,
      Map<String, dynamic> properties) {
    final String type = geometry['type'] ?? '';
    final dynamic coordinates = geometry['coordinates'];

    switch (type) {
      case 'Point':
        _addWaypoint(gpx, coordinates, properties);
        break;
      case 'LineString':
        _addTrack(gpx, [coordinates], properties);
        break;
      case 'MultiLineString':
        _addTrack(gpx, coordinates, properties);
        break;
      case 'Polygon':
        // Convert polygon to track (using exterior ring)
        if (coordinates != null && coordinates.isNotEmpty) {
          _addTrack(gpx, [coordinates[0]], properties);
        }
        break;
      case 'MultiPolygon':
        // Convert each polygon to a track
        for (final polygon in coordinates) {
          if (polygon.isNotEmpty) {
            _addTrack(gpx, [polygon[0]], properties);
          }
        }
        break;
      case 'GeometryCollection':
        final List<dynamic> geometries = geometry['geometries'] ?? [];
        for (final geom in geometries) {
          _processGeometry(gpx, geom, properties);
        }
        break;
    }
  }

  static void _addWaypoint(StringBuffer gpx, List<dynamic> coordinates,
      Map<String, dynamic> properties) {
    if (coordinates.length < 2) return;

    final double lon = coordinates[0].toDouble();
    final double lat = coordinates[1].toDouble();
    final double? ele =
        coordinates.length > 2 ? coordinates[2].toDouble() : null;

    gpx.writeln('  <wpt lat="$lat" lon="$lon">');

    if (ele != null) {
      gpx.writeln('    <ele>$ele</ele>');
    }

    final String name = properties['name']?.toString() ?? 'Waypoint';
    gpx.writeln('    <name>${_escapeXml(name)}</name>');

    if (properties['description'] != null) {
      gpx.writeln(
          '    <desc>${_escapeXml(properties['description'].toString())}</desc>');
    }

    gpx.writeln('  </wpt>');
  }

  static void _addTrack(StringBuffer gpx, List<dynamic> coordinatesList,
      Map<String, dynamic> properties) {
    gpx.writeln('  <trk>');

    final String name = properties['name']?.toString() ?? 'Track';
    gpx.writeln('    <name>${_escapeXml(name)}</name>');

    if (properties['description'] != null) {
      gpx.writeln(
          '    <desc>${_escapeXml(properties['description'].toString())}</desc>');
    }

    for (final coordinates in coordinatesList) {
      gpx.writeln('    <trkseg>');

      for (final coord in coordinates) {
        if (coord.length < 2) continue;

        final double lon = coord[0].toDouble();
        final double lat = coord[1].toDouble();
        final double? ele = coord.length > 2 ? coord[2].toDouble() : null;

        gpx.write('      <trkpt lat="$lat" lon="$lon">');
        if (ele != null) {
          gpx.write('<ele>$ele</ele>');
        }
        gpx.writeln('</trkpt>');
      }

      gpx.writeln('    </trkseg>');
    }

    gpx.writeln('  </trk>');
  }

  static String _escapeXml(String text) {
    return text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}
