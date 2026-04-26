import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../helpers/geo_json_to_gpx_converter.dart';
import '../../providers/geojson_state_provider.dart';
import 'geojson_creator_icon_button.dart';

/// A bottom sheet widget that displays a geo json preview.
class GeoJsonPreviewBottomSheet extends ConsumerStatefulWidget {
  const GeoJsonPreviewBottomSheet({
    super.key,
    required this.geoJson,
  });

  final Map<String, dynamic> geoJson;

  /// Method to show bottom sheet
  /// [context] is the context of the bottom sheet
  /// [geoJson] is the geo json to be displayed
  /// [useRootNavigator] is whether to use the root navigator
  static Future<T?> show<T>(
    BuildContext context, {
    required Map<String, dynamic> geoJson,
    bool useRootNavigator = true,
  }) {
    return context.showBottomSheet<T>(
      builder: (BuildContext context) {
        return GeoJsonPreviewBottomSheet(geoJson: geoJson);
      },
      useRootNavigator: useRootNavigator,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  ConsumerState<GeoJsonPreviewBottomSheet> createState() =>
      _GeoJsonPreviewBottomSheetState();
}

class _GeoJsonPreviewBottomSheetState
    extends ConsumerState<GeoJsonPreviewBottomSheet> {
  final _scrollController = ScrollController();

  /// Getter for geo json string data.
  String get _geoJsonString =>
      JsonEncoder.withIndent('    ').convert(widget.geoJson);

  /// Getter for gpx string data converted from the geo json string data.
  String get _gpxString =>
      GeoJsonToGpxConverter.convertGeoJsonToGpx(_geoJsonString);

  /// Variable for storing the status of toggling between geo json and gpx.
  bool _isGeoJson = true;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.only(top: 20.0),
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  title: Text(_isGeoJson ? 'GeoJson' : "GPX"),
                  automaticallyImplyLeading: false,
                  pinned: true,
                  elevation: 0.0,
                  scrolledUnderElevation: 0.0,
                  backgroundColor: context.theme.colorScheme.surface,
                  actions: [
                    IconButton(
                      onPressed: context.pop,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: EdgeInsets.only(
                    top: 16.0,
                    bottom: context.padding.bottom + 16.0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SelectableText(
                          _isGeoJson ? _geoJsonString : _gpxString,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.only(
                  right: 16.0,
                  bottom: context.padding.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 8.0,
                  children: [
                    GeoJsonCreatorIconButton(
                      icon: Icons.change_circle_outlined,
                      onClick: () {
                        setState(() {
                          _isGeoJson = !_isGeoJson;
                        });
                      },
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.copy_outlined,
                      onClick: () {
                        Clipboard.setData(
                          ClipboardData(
                            text: _isGeoJson ? _geoJsonString : _gpxString,
                          ),
                        );

                        Fluttertoast.showToast(msg: 'Copied to clipboard');
                      },
                    ),
                    GeoJsonCreatorIconButton(
                      icon: Icons.save_outlined,
                      onClick: _handleSave,
                    ),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  /// Method to handle on save
  ///
  Future<void> _handleSave() async {
    final geoJson = ref.read(geoJsonCreatorStateProvider).geoJson;
    if (geoJson.isEmpty) return;

    final downloadDir = await getDownloadsDirectory();

    if (downloadDir == null) {
      Fluttertoast.showToast(msg: "Download directory not found");
      return;
    }

    final geoJsonStr = await Isolate.run(
        () => JsonEncoder.withIndent('    ').convert(geoJson));

    final contents = _isGeoJson
        ? geoJsonStr
        : await Isolate.run(
            () => GeoJsonToGpxConverter.convertGeoJsonToGpx(geoJsonStr));

    final fileName =
        "collection-${DateTime.now().millisecondsSinceEpoch}.${_isGeoJson ? 'geojson' : 'gpx'}";

    final file = File('${downloadDir.path}/$fileName');
    await file.writeAsString(contents);
    Fluttertoast.showToast(msg: "$fileName saved");
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
}
