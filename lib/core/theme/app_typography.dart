import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// TaskFlow typography scale (Inter).
///
/// [AppTextStyles] exposes named styles for direct use in widgets;
/// [textTheme] feeds the central [ThemeData] in `app_theme.dart`.
abstract final class AppTextStyles {
  // ── Headings ──────────────────────────────────────────────────────────────
  /// 28 / 700 — dashboard greeting, page hero titles.
  static TextStyle get headlineLarge => GoogleFonts.inter(
    fontSize: 28,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// 24 / 700 — auth screen titles.
  static TextStyle get headlineMedium => GoogleFonts.inter(
    fontSize: 24,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  /// 20 / 700 — section titles.
  static TextStyle get headlineSmall => GoogleFonts.inter(
    fontSize: 20,
    height: 1.35,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  // ── Titles ────────────────────────────────────────────────────────────────
  /// 18 / 600 — card titles, app bar title, dialog title.
  static TextStyle get titleLarge => GoogleFonts.inter(
    fontSize: 18,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 16 / 600 — list item titles.
  static TextStyle get titleMedium => GoogleFonts.inter(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// 14 / 600 — compact list titles, tab labels.
  static TextStyle get titleSmall => GoogleFonts.inter(
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ── Body ──────────────────────────────────────────────────────────────────
  /// 16 / 400 — emphasized body copy.
  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// 14 / 400 — default body copy.
  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontSize: 14,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// 12 / 400 — dense body copy.
  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 12,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// 12 / 400 secondary — captions, timestamps, helper text.
  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 12,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // ── Labels (inherit color from their component) ───────────────────────────
  /// 14 / 600 — button labels.
  static TextStyle get labelLarge =>
      GoogleFonts.inter(fontSize: 14, height: 1.2, fontWeight: FontWeight.w600);

  /// 12 / 500 — chip and badge labels.
  static TextStyle get labelMedium =>
      GoogleFonts.inter(fontSize: 12, height: 1.2, fontWeight: FontWeight.w500);

  /// 11 / 600 — bottom navigation labels.
  static TextStyle get labelSmall =>
      GoogleFonts.inter(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600);

  /// Text theme applied to the central [ThemeData].
  static TextTheme get textTheme => TextTheme(
    displayMedium: _display(45),
    displaySmall: _display(32),
    headlineLarge: headlineLarge,
    headlineMedium: headlineMedium,
    headlineSmall: headlineSmall,
    titleLarge: titleLarge,
    titleMedium: titleMedium,
    titleSmall: titleSmall,
    bodyLarge: bodyLarge,
    bodyMedium: bodyMedium,
    bodySmall: bodySmall,
    labelLarge: labelLarge,
    labelMedium: labelMedium,
    labelSmall: labelSmall,
  );

  static TextStyle _display(double size) => GoogleFonts.inter(
    fontSize: size,
    height: 1.15,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );
}
