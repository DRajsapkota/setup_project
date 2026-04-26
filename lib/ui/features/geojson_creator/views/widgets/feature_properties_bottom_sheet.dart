import 'package:flutter/material.dart';
import 'package:flutter_project_starter_template/core/styles/naxa_app_theme.dart';
import 'package:flutter_project_starter_template/ui/common/naxa_app_button.dart';
import 'package:flutter_project_starter_template/ui/features/map/models/queried_feature.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';

/// A bottom sheet widget that displays a list of key-value pairs and allows adding new ones.
class FeaturePropertiesBottomSheet extends ConsumerStatefulWidget {
  const FeaturePropertiesBottomSheet({
    super.key,
    required this.feature,
    this.onAdd,
  });

  final QueriedFeature feature;

  /// Callback when a new property is added.
  /// The first argument is the id of the feature,
  /// the second is the key,
  /// and the third is the value.
  final void Function(dynamic, String, String)? onAdd;

  /// Method to show bottom sheet
  /// [context] is the context of the bottom sheet
  /// [feature] is the feature to show properties for
  /// [onAdd] is the callback to be called when a new property is added
  /// [useRootNavigator] is whether to use the root navigator
  static Future<T?> show<T>(
    BuildContext context, {
    required QueriedFeature feature,
    void Function(dynamic, String, String)? onAdd,
    bool useRootNavigator = true,
  }) {
    return context.showBottomSheet<T>(
      builder: (BuildContext context) {
        return FeaturePropertiesBottomSheet(
          feature: feature,
          onAdd: onAdd,
        );
      },
      useRootNavigator: useRootNavigator,
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
        topLeft: Radius.circular(20.0),
        topRight: Radius.circular(20.0),
      )),
    );
  }

  @override
  ConsumerState<FeaturePropertiesBottomSheet> createState() =>
      _FeaturePropertiesBottomSheetState();
}

class _FeaturePropertiesBottomSheetState
    extends ConsumerState<FeaturePropertiesBottomSheet> {
  final _keyController = TextEditingController();
  final _valueController = TextEditingController();
  final _scrollController = ScrollController();

  final _properties = ValueNotifier<Map<String, dynamic>>({});

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _properties.value = {...?widget.feature.properties};
    });
  }

  @override
  Widget build(BuildContext context) {
    final double bottomSheetMaxHeight = context.height * 0.8;
    final double dynamicHeight = bottomSheetMaxHeight + context.padding.bottom;

    return Material(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(20.0),
        topRight: Radius.circular(20.0),
      ),
      child: Container(
        height: dynamicHeight,
        padding: EdgeInsets.only(
          top: 12.0,
          left: 16.0,
          right: 16.0,
          bottom: context.padding.bottom + 16.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Feature Properties',
                  style: context.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: _properties,
                builder: (_, properties, child) {
                  if (properties.isEmpty) {
                    return const Center(
                        child: Text('No properties. Add one below!'));
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    itemCount: properties.length,
                    itemBuilder: (BuildContext listItemContext, int index) {
                      final String key = properties.keys.elementAt(index);
                      final dynamic value = properties.values.elementAt(index);
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 4.0),
                        child: Container(
                          padding: EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                key,
                                style: context.textTheme.semibold14,
                              ),
                              Text(
                                value.toString(),
                                style: context.textTheme.regular14,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'New Property',
              style: context.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyController,
              decoration: const InputDecoration(
                labelText: 'Key',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label_important),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _valueController,
              decoration: const InputDecoration(
                labelText: 'Value',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_note),
              ),
              keyboardType:
                  TextInputType.text, // Allows flexible input for parsing
            ),
            const SizedBox(height: 16),
            NaxaAppButton(
              onPressed: () {
                final String key = _keyController.text;
                final String value = _valueController.text;

                if (key.trim().isEmpty) {
                  Fluttertoast.showToast(msg: 'Key cannot be empty!');
                  return;
                }

                // Access the KeyValueData from the provider and add the new entry
                _properties.value = {
                  ..._properties.value,
                  key: value,
                };

                // Trigger the onAdd callback if provided
                widget.onAdd?.call(widget.feature.id, key, value);

                // Clear the text fields after adding
                _keyController.clear();
                _valueController.clear();

                // Scroll to the end of the list to show the newly added item
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  }
                });
              },
              text: "Add",
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    _valueController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
