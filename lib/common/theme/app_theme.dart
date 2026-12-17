import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

export 'app_colors.dart';
export 'app_text_styles.dart';

abstract final class AppTheme {
  static final light = ThemeData(
    useMaterial3: true,
    fontFamily: AppTextStyles.fontFamily,
    scaffoldBackgroundColor: AppColors.white,
    colorScheme: const ColorScheme.light(
      primary: AppColors.neonGreen,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.paleGreen,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.focusGreen,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.mutedInk,
      surfaceContainerLow: AppColors.surface,
      outline: AppColors.fieldBorder,
      outlineVariant: AppColors.border,
      error: AppColors.error,
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: AppTextStyles.title,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.surface,
      labelStyle: AppTextStyles.supporting,
      floatingLabelStyle: AppTextStyles.supporting.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: _fieldBorder(),
      enabledBorder: _fieldBorder(),
      focusedBorder: _fieldBorder(color: AppColors.focusGreen, width: 2),
      errorBorder: _fieldBorder(color: AppColors.error),
      focusedErrorBorder: _fieldBorder(color: AppColors.error, width: 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.neonGreen,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.surface,
        disabledForegroundColor: AppColors.mutedInk,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        textStyle: AppTextStyles.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.focusGreen),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.focusGreen,
      selectionColor: AppColors.paleGreen,
      selectionHandleColor: AppColors.focusGreen,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.focusGreen,
    ),
  );

  static OutlineInputBorder _fieldBorder({
    Color color = AppColors.fieldBorder,
    double width = 1,
  }) => OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radius.circular(16)),
    borderSide: BorderSide(color: color, width: width),
  );
}
