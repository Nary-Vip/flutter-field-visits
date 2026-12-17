import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const fontFamily = 'DM Sans';

  static const pageTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.ink,
    fontSize: 36,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
  );

  static const title = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.ink,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );

  static const visitTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.ink,
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
  );

  static const body = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.ink,
    fontSize: 16,
    height: 1.4,
  );

  static const supporting = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.mutedInk,
    fontSize: 14,
    height: 1.35,
  );

  static const button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const status = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.ink,
    fontSize: 12,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );
}
