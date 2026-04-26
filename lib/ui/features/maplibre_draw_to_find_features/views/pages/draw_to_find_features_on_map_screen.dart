import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_project_starter_template/ui/common/naxa_circular_icon_button.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../../core/services/router/app_router.dart';
import '../../../../../core/styles/naxa_app_colors.dart';
import '../widgets/draw_shape_view.dart';
import '../../../../common/shimmer.dart';
import '../../models/queried_feature.dart';
import '../../../../../utils/logger.dart';
import '../../providers/draw_to_find_features_on_map_state_provider.dart';

class DrawToFindFeaturesOnMapScreen extends ConsumerStatefulWidget {
  const DrawToFindFeaturesOnMapScreen({super.key});

  /// Method to navigate to this screen
  ///
  static Future<T?> navigate<T>(BuildContext context) async {
    return context.pushNamed(AppRouter.drawToFindFeatures.toPathName);
  }

  @override
  ConsumerState<DrawToFindFeaturesOnMapScreen> createState() =>
      _DrawToFindFeaturesOnMapScreenState();
}

class _DrawToFindFeaturesOnMapScreenState
    extends ConsumerState<DrawToFindFeaturesOnMapScreen> {
  /// Selected drawing mode
  ///
  final _drawingMode = ValueNotifier<DrawingShape>(DrawingShape.none);

  /// Method to handle on drawing mode changed
  ///
  void _onDrawingModeChanged(DrawingShape mode) {
    _drawingMode.value = mode;
    _foundFeatures.value = null;
  }

  /// Found features
  ///
  final _foundFeatures = ValueNotifier<int?>(null);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: Stack(
          children: [
            NaxaMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(24.76, 28.9),
              ),
              onMapCreated: (controller) => ref
                  .read(drawToFindFeaturesOnMapStateProvider.notifier)
                  .onMapCreated(
                    controller,
                    onFeatureClick: _handleOnFeatureClicked,
                  ),
              onStyleLoadedCallback: ref
                  .read(drawToFindFeaturesOnMapStateProvider.notifier)
                  .onStyleLoaded,
            ),
            ValueListenableBuilder<DrawingShape>(
              valueListenable: _drawingMode,
              builder: (_, mode, child) {
                return Stack(
                  children: [
                    DrawShapeView(
                      onDrawingComplete: _queryRenderedFeaturesInDrawingShape,
                      onDrawing: _queryRenderedFeaturesInDrawingShape,
                      mode: mode,
                      drawingColor: Colors.red,
                      strokeWidth: 2.0,
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: context.padding.top + 20.0,
                          right: 16.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 8.0,
                          children: [
                            NaxaCircularIconButton(
                              icon: Icons.circle_outlined,
                              backgroundColor:
                                  _drawingMode.value == DrawingShape.circle
                                      ? context.theme.colorScheme.primary
                                      : null,
                              iconColor:
                                  _drawingMode.value == DrawingShape.circle
                                      ? context.theme.colorScheme.onPrimary
                                      : null,
                              onClick: () {
                                if (_drawingMode.value != DrawingShape.circle) {
                                  _onDrawingModeChanged(DrawingShape.circle);
                                }
                              },
                            ),
                            NaxaCircularIconButton(
                              icon: Icons.rectangle_outlined,
                              backgroundColor:
                                  _drawingMode.value == DrawingShape.rectangle
                                      ? context.theme.colorScheme.primary
                                      : null,
                              iconColor:
                                  _drawingMode.value == DrawingShape.rectangle
                                      ? context.theme.colorScheme.onPrimary
                                      : null,
                              onClick: () {
                                if (_drawingMode.value !=
                                    DrawingShape.rectangle) {
                                  _onDrawingModeChanged(DrawingShape.rectangle);
                                }
                              },
                            ),
                            NaxaCircularIconButton(
                              icon: Icons.text_rotation_angledown,
                              backgroundColor:
                                  _drawingMode.value == DrawingShape.triangle
                                      ? context.theme.colorScheme.primary
                                      : null,
                              iconColor:
                                  _drawingMode.value == DrawingShape.triangle
                                      ? context.theme.colorScheme.onPrimary
                                      : null,
                              onClick: () {
                                if (_drawingMode.value !=
                                    DrawingShape.triangle) {
                                  _onDrawingModeChanged(DrawingShape.triangle);
                                }
                              },
                            ),
                            NaxaCircularIconButton(
                              icon: Icons.format_shapes,
                              backgroundColor:
                                  _drawingMode.value == DrawingShape.custom
                                      ? context.theme.colorScheme.primary
                                      : null,
                              iconColor:
                                  _drawingMode.value == DrawingShape.custom
                                      ? context.theme.colorScheme.onPrimary
                                      : null,
                              onClick: () {
                                if (_drawingMode.value != DrawingShape.custom) {
                                  _onDrawingModeChanged(DrawingShape.custom);
                                }
                              },
                            ),
                            if (_drawingMode.value != DrawingShape.none)
                              NaxaCircularIconButton(
                                icon: Icons.clear_outlined,
                                onClick: () {
                                  _onDrawingModeChanged(DrawingShape.none);
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: context.padding.bottom + 16.0,
                          right: 16.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 8.0,
                          children: [
                            NaxaCircularIconButton(
                              icon: Icons.zoom_in,
                              onClick: ref
                                  .read(drawToFindFeaturesOnMapStateProvider
                                      .notifier)
                                  .zoomIn,
                            ),
                            NaxaCircularIconButton(
                              icon: Icons.zoom_out,
                              onClick: ref
                                  .read(drawToFindFeaturesOnMapStateProvider
                                      .notifier)
                                  .zoomOut,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            Align(
              alignment: Alignment.bottomCenter,
              child: ValueListenableBuilder(
                valueListenable: _foundFeatures,
                builder: (_, count, child) {
                  if (count == null) return const SizedBox();
                  return Padding(
                    padding:
                        EdgeInsets.only(bottom: context.padding.bottom + 24.0),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$count',
                            style:
                                context.theme.textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text: ' features',
                            style: context.theme.textTheme.titleMedium,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Shimmer Animation
            Consumer(
              builder: (context, ref, child) {
                final fullyLoaded = ref.watch(
                  drawToFindFeaturesOnMapStateProvider.select(
                    (s) => s.fullyLoaded,
                  ),
                );
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 275),
                  child: fullyLoaded
                      ? const SizedBox()
                      : Shimmer(
                          opacity: 0.25,
                          child: Shimmer.loadingContainer(
                            context,
                            color: NaxaAppColors.white,
                            radius: 0,
                          ),
                        ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Method to handle on Feature Click
  ///
  Future<void> _handleOnFeatureClicked(
    LatLng? latLng,
    QueriedFeature? feature,
  ) async {
    // Handle on feature click here
    Logger.logMessage(feature?.properties?.toString() ?? "null");
  }

  /// Method to query rendered feature in drawing shape area
  ///
  Future<void> _queryRenderedFeaturesInDrawingShape(
    DrawnShape shape,
  ) async {
    // Get drawing area bounds
    final rect = shape.bounds;

    // Get device pixel ratio
    final scale = mounted ? context.mediaQuery.devicePixelRatio : 1.0;

    // Query rendered features in drawing area
    final featuresJson = await ref
        .read(drawToFindFeaturesOnMapStateProvider.notifier)
        .libreController
        ?.queryRenderedFeaturesInRect(
          Rect.fromLTRB(
            rect.left * scale,
            rect.top * scale,
            rect.right * scale,
            rect.bottom * scale,
          ),
          ["circleLayerId"],
          null,
        );

    // Else converted in to query rendered features
    final features =
        featuresJson?.map((e) => QueriedFeature.fromJson(e)).toList();

    // Filter features based on the drawing shape
    final filtered = await _filterFeatures(features, shape, scale);

    // Do what ever you want to do here
    // Show bottom sheet with list of features or something else
    Logger.logMessage('[Queried] ${filtered?.length}');

    // I am just showing the count on the screen
    _foundFeatures.value = filtered?.length;
  }

  /// Filter features that are within the given shape
  ///
  Future<List<QueriedFeature>?> _filterFeatures(
    List<QueriedFeature>? features,
    DrawnShape shape,
    double scale,
  ) async {
    // If result is rectangle, return all features
    // Since rectangle doesn't need additional filtering
    // as the bounding box query is sufficient
    if (shape is RectangleShape) return features;

    // Else perform the filtering
    final latLngs = features
        ?.map((f) {
          final latLng = _getFeatureLatLngCoordinate(f);
          if (latLng == null) return null;
          return latLng;
        })
        .nonNulls
        .toList();

    final points = await ref
        .read(drawToFindFeaturesOnMapStateProvider.notifier)
        .libreController
        ?.toScreenLocationBatch(latLngs ?? []);

    final offsets = points
        ?.map((p) => Offset(p.x.toDouble() / scale, p.y.toDouble() / scale))
        .where((e) => shape.contains(e))
        .toList();

    final filtered = offsets?.indexed
        .map((e) {
          try {
            final associatedLatLng = latLngs?.indexed.elementAt(e.$1);
            final associatedFeature = features?[associatedLatLng!.$1];
            return associatedFeature;
          } catch (e) {
            return null;
          }
        })
        .nonNulls
        .toList();

    return filtered;
  }

  /// Helper method to extract point coordinates from feature
  ///
  static LatLng? _getFeatureLatLngCoordinate(QueriedFeature feature) {
    final geometry = feature.geometry;
    if (geometry == null) return null;

    switch (geometry['type']) {
      case 'Point':
        return _extractPointFromGeometry(geometry);
      case 'LineString':
        final points = _extractPointsFromLineString(geometry);
        return points.isNotEmpty ? points.first : null;
      case 'Polygon':
        return _calculatePolygonCentroid(geometry);
      default:
        return null;
    }
  }

  /// Extract single point from Point geometry
  ///
  static LatLng? _extractPointFromGeometry(dynamic geometry) {
    final coordinates = geometry['coordinates'] as List?;
    if (coordinates != null && coordinates.length >= 2) {
      return LatLng(coordinates[1], coordinates[0]);
    }
    return null;
  }

  /// Extract points from LineString geometry
  ///
  static List<LatLng> _extractPointsFromLineString(
    Map<String, dynamic> geometry,
  ) {
    final coordinates = geometry['coordinates'] as List?;
    if (coordinates == null) return [];

    return coordinates.map((coord) {
      final coordList = coord as List;
      return LatLng(coordList[1], coordList[0]);
    }).toList();
  }

  /// Calculate polygon centroid
  ///
  static LatLng? _calculatePolygonCentroid(Map<String, dynamic> geometry) {
    final coordinates = geometry['coordinates'] as List?;
    if (coordinates == null || coordinates.isEmpty) return null;

    final ring = coordinates.first as List;
    if (ring.isEmpty) return null;

    double sumLat = 0;
    double sumLng = 0;

    for (final coord in ring) {
      final coordList = coord as List;
      sumLat += coordList[1];
      sumLng += coordList[0];
    }

    return LatLng(sumLat / ring.length, sumLng / ring.length);
  }
}
