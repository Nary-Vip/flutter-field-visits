import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTextStyles {
  static const pageTitle = TextStyle(
    color: AppColors.ink,
    fontSize: 38,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
  );

  static const title = TextStyle(
    color: AppColors.ink,
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );

  static const body = TextStyle(
    color: AppColors.ink,
    fontSize: 16,
    height: 1.4,
  );

  static const supporting = TextStyle(
    color: AppColors.mutedInk,
    fontSize: 14,
    height: 1.35,
  );

  static const button = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

  static const status = TextStyle(
    color: AppColors.ink,
    fontSize: 12,
    height: 1.25,
    fontWeight: FontWeight.w700,
  );
}
