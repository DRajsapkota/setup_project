import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../../core/services/router/app_router.dart';
import '../../../map/enums/map_styles.dart';
import '../../../../common/shimmer.dart';
import '../../../../../../utils/extension_functions.dart';
import '../../../map/models/queried_feature.dart';
import '../../enums/feature_geometry_type.dart';
import '../../providers/geojson_state_provider.dart';
import '../widgets/feature_properties_bottom_sheet.dart';
import '../widgets/geojson_creator_icon_button.dart';
import '../widgets/geojson_preview_bottom_sheet.dart';

class GeoJsonCreator extends ConsumerStatefulWidget {
  const GeoJsonCreator({super.key});

  /// Method to navigate to this screen
  ///
  static Future<T?> navigate<T>(BuildContext context) async {
    return context.pushNamed(AppRouter.geoJsonCreator.toPathName);
  }

  @override
  ConsumerState<GeoJsonCreator> createState() => _GeoJsonCreatorState();
}

class _GeoJsonCreatorState extends ConsumerState<GeoJsonCreator> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        NaxaMap(
          initialCameraPosition: CameraPosition(
            target: const LatLng(
              23.78,
              85.78,
            ),
          ),
          styleString: context.isDarkTheme
              ? MapStyles.dark.styleString
              : MapStyles.light.styleString,
          compassEnabled: false,
          onMapCreated: (controller) => ref
              .read(geoJsonCreatorStateProvider.notifier)
              .onMapCreated(controller, onFeatureClick: _onFeatureClick),
          onStyleLoadedCallback:
              ref.read(geoJsonCreatorStateProvider.notifier).onStyleLoaded,
          onMapClick: ref.read(geoJsonCreatorStateProvider.notifier).onMapClick,
          onMapLongClick:
              ref.read(geoJsonCreatorStateProvider.notifier).onMapClick,
          trackCameraPosition: true,
        ),
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: EdgeInsets.only(
              top: context.mediaQuery.padding.top + 16.0,
              right: 16.0,
            ),
            child: Consumer(
              builder: (_, ref, child) {
                final features = ref.watch(
                    geoJsonCreatorStateProvider.select((s) => s.features));

                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 275),
                  child: features.isNotEmpty
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 8.0,
                          children: [
                            // GeoJsonCreatorIconButton(
                            //   icon: Icons.save,
                            //   onClick: _handleSave,
                            // ),
                            GeoJsonCreatorIconButton(
                              icon: Icons.visibility_outlined,
                              onClick: () {
                                GeoJsonPreviewBottomSheet.show(
                                  context,
                                  geoJson: ref
                                      .read(geoJsonCreatorStateProvider)
                                      .geoJson,
                                );
                              },
                            ),
                          ],
                        )
                      : const SizedBox(),
                );
              },
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: context.mediaQuery.padding.bottom + 16.0,
              right: 16.0,
            ),
            child: Consumer(
              builder: (_, ref, child) {
                final type = ref.watch(geoJsonCreatorStateProvider
                    .select((s) => s.activeDrawableGeometryType));
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 8.0,
                  children: [
                    Consumer(
                      builder: (_, ref, child) {
                        final isUndoAvailable = ref.watch(
                          geoJsonCreatorStateProvider.select(
                            (s) => s.isUndoAvailable,
                          ),
                        );

                        return AnimatedSwitcher(
                          duration: const Duration(milliseconds: 275),
                          child: isUndoAvailable
                              ? GeoJsonCreatorIconButton(
                                  icon: Icons.undo_outlined,
                                  onClick: ref
                                      .read(
                                          geoJsonCreatorStateProvider.notifier)
                                      .undo,
                                )
                              : const SizedBox(),
                        );
                      },
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.circle_outlined,
                      onClick: () {
                        ref
                            .read(geoJsonCreatorStateProvider.notifier)
                            .onFeatureTypeSelected(
                              FeatureGeometryType.point,
                            );
                      },
                      selected: type == FeatureGeometryType.point,
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.polyline_outlined,
                      onClick: () {
                        ref
                            .read(geoJsonCreatorStateProvider.notifier)
                            .onFeatureTypeSelected(
                              FeatureGeometryType.lineString,
                            );
                      },
                      selected: type == FeatureGeometryType.lineString,
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.rectangle_outlined,
                      onClick: () {
                        ref
                            .read(geoJsonCreatorStateProvider.notifier)
                            .onFeatureTypeSelected(
                              FeatureGeometryType.polygon,
                            );
                      },
                      selected: type == FeatureGeometryType.polygon,
                    ),
                    SizedBox(height: 16.0),
                    GeoJsonCreatorIconButton(
                      icon: Icons.layers_outlined,
                      onClick: () {},
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.my_location_outlined,
                      onClick: ref
                          .read(geoJsonCreatorStateProvider.notifier)
                          .locateUserCurrentLocation,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Consumer(
          builder: (_, ref1, child) {
            final isMapReady = ref1.watch(
              geoJsonCreatorStateProvider.select(
                (s) => s.isMapReady,
              ),
            );

            if (!isMapReady) {
              Shimmer(
                loading: true,
                opacity: 0.25,
                child: Shimmer.loadingContainer(
                  context,
                  color: context.theme.colorScheme.surface,
                  opacity: 0.5,
                  radius: 0.0,
                ),
              );
            }

            return SizedBox();
          },
        ),
      ],
    );
  }

  /// Method to handle on feature click callback
  ///
  void _onFeatureClick(LatLng? latLng, QueriedFeature? feature) {
    if (feature == null) return;
    FeaturePropertiesBottomSheet.show(
      context,
      feature: feature,
      onAdd: (id, key, value) {
        ref.read(geoJsonCreatorStateProvider.notifier).addProperties(
          id,
          {key: value},
        );
      },
    );
  }

  /// Method to handle on save
  ///
  // Future<void> _handleSave() async {
  //   final geoJson = ref.read(geoJsonCreatorStateProvider).geoJson;
  //   if (geoJson.isEmpty) return;
  //
  //   final downloadDir = await getDownloadsDirectory();
  //
  //   if (downloadDir == null) {
  //     Fluttertoast.showToast(msg: "Download directory not found");
  //     return;
  //   }
  //
  //   final geoJsonStr = await Isolate.run(
  //       () => JsonEncoder.withIndent('    ').convert(geoJson));
  //
  //   final fileName =
  //       "collection-${DateTime.now().millisecondsSinceEpoch}.geojson";
  //
  //   final file = File('${downloadDir.path}/$fileName');
  //   await file.writeAsString(geoJsonStr);
  //   Fluttertoast.showToast(msg: "$fileName saved");
  // }

  @override
  void dispose() {
    super.dispose();
  }
}
