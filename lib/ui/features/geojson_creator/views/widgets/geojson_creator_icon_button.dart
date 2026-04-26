import 'package:flutter/material.dart';
import 'package:flutter_project_starter_template/utils/extension_functions.dart';

import '../../../../common/naxa_circular_icon_button.dart';

class GeoJsonCreatorIconButton extends StatelessWidget {
  const GeoJsonCreatorIconButton({
    super.key,
    this.icon,
    this.selected = false,
    this.onClick,
  });

  final dynamic icon;
  final bool selected;
  final VoidCallback? onClick;

  @override
  Widget build(BuildContext context) {
    return NaxaCircularIconButton(
      icon: icon,
      onClick: onClick,
      hasBorder: false,
      elevation: 10,
      backgroundColor: selected ? context.theme.colorScheme.primary : null,
      iconColor: selected ? context.theme.colorScheme.onPrimary : null,
    );
  }
}
