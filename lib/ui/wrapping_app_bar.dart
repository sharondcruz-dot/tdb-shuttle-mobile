import 'dart:math';

import 'package:flutter/material.dart';

/// An [AppBar] whose title wraps onto more lines, and grows taller, instead
/// of being cut off at large font sizes or with long Malayalam titles.
///
/// An app bar's height has to be known before it is laid out, so the title
/// is measured here with the same style, font scale and room it will get.
AppBar wrappingAppBar(
  BuildContext context, {
  required String title,
  List<Widget> actions = const [],
}) {
  final theme = Theme.of(context);
  final style = theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;
  final hasBackButton = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
  // The room the toolbar leaves the title: the screen, less the back
  // button, the 48 dp action buttons and the spacing around the title.
  final room =
      MediaQuery.sizeOf(context).width -
      (hasBackButton ? kToolbarHeight : 0) -
      actions.length * kMinInteractiveDimension -
      2 * NavigationToolbar.kMiddleSpacing;
  final painter = TextPainter(
    text: TextSpan(text: title, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: max(room, 1));
  final height = max(kToolbarHeight, painter.height + 16);
  painter.dispose();
  return AppBar(
    toolbarHeight: height,
    actions: actions,
    title: Text(title, softWrap: true, overflow: TextOverflow.visible),
  );
}
