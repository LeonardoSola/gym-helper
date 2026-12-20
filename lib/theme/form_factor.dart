import 'package:flutter/widgets.dart';

/// Whether the app is running on a watch or a phone.
///
/// Watches are told apart by size: Wear OS screens are around 190 to 230 dp,
/// while the smallest phones are 320 dp wide.
abstract final class FormFactor {
  static const double _watchMaxShortestSide = 300;

  static bool isWatch(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide < _watchMaxShortestSide;
}
