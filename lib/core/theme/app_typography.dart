import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Typography scale using bundled Plus Jakarta Sans.
/// - Display: 28/34, semibold
/// - Title:   18/24, semibold
/// - Body:    15/22, regular
/// - Caption: 12/16, medium, secondary color
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'PlusJakartaSans';

  static TextStyle display({Color color = AppColors.darkTextPrimary}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        height: 34 / 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.5,
        color: color,
      );

  static TextStyle title({Color color = AppColors.darkTextPrimary}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle body({Color color = AppColors.darkTextPrimary}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: color,
      );

  static TextStyle caption({Color color = AppColors.darkTextSecondary}) => TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: color,
      );

  /// Applies tabular numerals for aligned times and counts.
  static TextStyle tabular(TextStyle base) => base.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
