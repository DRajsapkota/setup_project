import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../enums/map_styles.dart';

final selectedMapStyleProvider =
    NotifierProvider<SelectedMapStyleStateNotifier, MapStyles>(
        SelectedMapStyleStateNotifier.new);

class SelectedMapStyleStateNotifier extends Notifier<MapStyles> {
  @override
  MapStyles build() => MapStyles.light;

  /// Method to update the map Style
  ///
  void updateStyle(MapStyles style) {
    // If already selected, just return from here
    if (state == style) return;

    // Update the state with new style
    state = style;
  }
}
