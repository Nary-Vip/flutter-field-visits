import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const quick = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 220);
  static const curve = Curves.easeOutCubic;

  static Duration duration(
    BuildContext context, [
    Duration duration = standard,
  ]) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
