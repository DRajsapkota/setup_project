import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../../utils/extension_functions.dart';
import '../../../../../utils/logger.dart';
import '../../../../../../core/services/router/app_router.dart';
import '../../../geojson_creator/views/pages/geojson_creator.dart';
import '../../../maplibre_draw_to_find_features/views/pages/draw_to_find_features_on_map_screen.dart';
import '../../../maplibre_widget_layer/views/pages/maplibre_widget_layers_sample_page.dart';
import '../../../todos/views/pages/todos_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  LatLng? _latLng;
  bool value = true;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        floatingActionButton: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.small(
              heroTag: "locationPicker",
              onPressed: () async {
                final result = await context.pushNamed(
                  AppRouter.locationPicker.toPathName,
                  queryParameters: _latLng != null
                      ? {
                          'latitude': _latLng?.latitude.toString(),
                          'longitude': _latLng?.longitude.toString(),
                        }
                      : {},
                );

                if (result is LatLng) {
                  setState(() {
                    _latLng = result;
                  });
                  Logger.logMessage(
                      " latitude: ${result.latitude}, longitude: ${result.longitude}");
                }
              },
              child: const Icon(Icons.location_pin),
            ),
            FloatingActionButton.small(
              heroTag: "languageSettings",
              onPressed: () {
                context.pushNamed(AppRouter.languages.toPathName);
              },
              child: const Icon(Icons.translate),
            ),
            FloatingActionButton.small(
              heroTag: "todos",
              onPressed: () => TodosScreen.navigate(context),
              child: const Icon(Icons.list_alt),
            ),
            FloatingActionButton.small(
              heroTag: "geoJsonCreator",
              onPressed: () => GeoJsonCreator.navigate(context),
              child: const Icon(Icons.polyline_outlined),
            ),
            FloatingActionButton.small(
              heroTag: "widgetLayers",
              onPressed: () => MapLibreWidgetLayersSamplePage.navigate(context),
              child: const Icon(Icons.layers),
            ),
            FloatingActionButton.small(
              heroTag: "drawToFindFeaturesOnMap",
              onPressed: () => DrawToFindFeaturesOnMapScreen.navigate(context),
              child: const Icon(Icons.draw_outlined),
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${context.appLocalization.tab_home} - ${context.flavorConfiguration.flavor.name}',
                style: context.textTheme.titleLarge,
              ),
              if (_latLng != null)
                Text(
                    'LatLng(${_latLng?.latitude.toStringAsFixed(4) ?? ''}, ${_latLng?.longitude.toStringAsFixed(4) ?? ''})')
            ],
          ),
        ),
      ),
    );
  }
}
