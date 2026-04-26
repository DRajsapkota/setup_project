import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_project_starter_template/ui/common/naxa_app_button.dart';
import 'package:flutter_project_starter_template/ui/common/search_box.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';
import 'package:flutter_project_starter_template/utils/logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:naxa_maplibre_gl/naxa_maplibre_gl.dart';

import '../../../../../core/services/router/app_router.dart';
import '../../models/geojson.dart';
import '../widgets/maplibre_points_widget_layer.dart';

class MapLibreWidgetLayersSamplePage extends ConsumerStatefulWidget {
  const MapLibreWidgetLayersSamplePage({super.key});

  /// Method to navigate to this screen
  ///
  static Future<T?> navigate<T>(BuildContext context) async {
    return context.pushNamed(AppRouter.widgetLayers.toPathName);
  }

  @override
  ConsumerState<MapLibreWidgetLayersSamplePage> createState() =>
      _MapLibreWidgetLayersSamplePageState();
}

class _MapLibreWidgetLayersSamplePageState
    extends ConsumerState<MapLibreWidgetLayersSamplePage> {
  MapLibreMapController? _libreController;

  final _geoJsonTextController = TextEditingController();

  Map<String, dynamic> _geoJsonMap = const {
    "type": "FeatureCollection",
    "features": [
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "Point",
          "coordinates": [85.32158711544304, 27.7358057071891]
        },
        "id": "1"
      },
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "Point",
          "coordinates": [85.28967930584395, 27.71380979603373]
        },
        "id": "2"
      },
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "Point",
          "coordinates": [85.30563768447553, 27.67559044600621]
        },
        "id": "3"
      },
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "Point",
          "coordinates": [85.36082299240485, 27.704073869913415]
        },
        "id": "4"
      },
      {
        "type": "Feature",
        "properties": {},
        "geometry": {
          "type": "Point",
          "coordinates": [85.3208026321741, 27.709637367967375]
        },
        "id": "5"
      }
    ]
  };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: SizedBox(
            height: 48.0,
            child: Row(
              children: [
                Expanded(
                  child: SearchBox(
                    controller: _geoJsonTextController,
                    hint: "Paste geojson string here...",
                    prefixIcon: Icons.data_object,
                  ),
                ),
                NaxaAppButton(
                  text: "Load",
                  width: 80.0,
                  onPressed: () {
                    if (_geoJsonTextController.text.trim().isEmpty) return;

                    try {
                      final decoded = jsonDecode(_geoJsonTextController.text);
                      setState(() {
                        _geoJsonMap = decoded;
                      });
                    } catch (e) {
                      Logger.logError(e);
                    }
                  },
                  margin: EdgeInsets.symmetric(horizontal: 12.0),
                ),
              ],
            ),
          ),
        ),
        body: Stack(
          children: [
            NaxaMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(27.6933192, 85.3474295),
              ),
              onMapCreated: (controller) {
                _libreController = controller;
              },
              trackCameraPosition: true,
            ),
            MapLibrePointsWidgetLayer(
              geoJson: GeoJson.fromJson(_geoJsonMap),
              cluster: true,
              clusterRadius: 20,
              enableAnimation: true,
              controllerBuilder: () => _libreController,
              pointBuilder: (feature) => GestureDetector(
                onTap: () {
                  Logger.logMessage("Clicked \n ${feature.toJson()}");
                },
                child: Container(
                  width: 20.0,
                  height: 20.0,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20.0),
                    border: Border.all(
                      color: Colors.white,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
              clusterPointBuilder: (feature) {
                final defaultSize = 28.0;
                final size = defaultSize +
                    ((feature.clusteredFeatures?.length ?? 1) * 0.075);

                return Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(size),
                    border: Border.all(
                      color: Colors.white,
                      width: 2.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      feature.clusteredFeatures?.length.toString() ?? '',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
              filter: (feature) => true,
            ),
          ],
        ),
      ),
    );
  }
}
