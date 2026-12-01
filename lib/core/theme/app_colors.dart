import 'package:flutter/material.dart';

/// TaskFlow color palette.
///
/// Single source of truth for every color used in the app.
/// Never hardcode a [Color] inside widgets — always reference [AppColors].
abstract final class AppColors {
  // Opening experience: deep blue with cool, light surfaces.
  static const Color midnight = Color(0xFF0B1735);
  static const Color ocean = Color(0xFF163C83);
  static const Color openingCanvas = Color(0xFFF3F6FC);
  static const Color mint = Color(0xFF5EEAD4);
  // ── Brand ─────────────────────────────────────────────────────────────────
  /// Primary brand blue (#2563EB).
  static const Color primary = Color(0xFF2563EB);

  /// Pressed / active state of the primary blue.
  static const Color primaryDark = Color(0xFF1D4ED8);

  /// Light primary tint for icons on dark backgrounds.
  static const Color primaryLight = Color(0xFF93C5FD);

  /// Very soft primary background (chips, selected states, soft fills).
  static const Color primarySoft = Color(0xFFEFF6FF);

  // ── Background & surface ──────────────────────────────────────────────────
  /// App background (#F8FAFC).
  static const Color background = Color(0xFFF8FAFC);

  /// Cards, sheets, dialogs (#FFFFFF).
  static const Color surface = Color(0xFFFFFFFF);

  /// Default hairline / separator (#E2E8F0).
  static const Color border = Color(0xFFE2E8F0);

  /// Softer separator for inset dividers.
  static const Color borderLight = Color(0xFFF1F5F9);

  // ── Text ──────────────────────────────────────────────────────────────────
  /// Headings and body copy (#0F172A).
  static const Color textPrimary = Color(0xFF0F172A);

  /// Supporting copy, captions, inactive labels (#64748B).
  static const Color textSecondary = Color(0xFF64748B);

  /// Placeholders and disabled content (#94A3B8).
  static const Color textDisabled = Color(0xFF94A3B8);

  // ── Semantic ──────────────────────────────────────────────────────────────
  /// Completed / positive state (#16A34A).
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);

  /// Medium priority / attention (#F59E0B).
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningSoft = Color(0xFFFEF3C7);

  /// High priority / destructive action (#EF4444).
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEE2E2);

  // ── Effects ───────────────────────────────────────────────────────────────
  /// Scrim behind bottom sheets and dialogs.
  static const Color scrim = Color(0x520F172A);

  /// Default shadow color (slate-900 at low alpha) for thin, subtle shadows.
  static const Color shadow = Color(0x140F172A);

  // ── Category palette ──────────────────────────────────────────────────────
  /// Colors offered by Category Management (Phase 4). Each category stores
  /// one of these; rendered as dot / avatar / soft background.
  static const List<Color> categoryPalette = [
    Color(0xFF2563EB), // Blue   — Akademik
    Color(0xFF7C3AED), // Violet — Pekerjaan
    Color(0xFF0D9488), // Teal   — Personal
    Color(0xFFF59E0B), // Amber  — Organisasi
    Color(0xFFEF4444), // Red    — Kesehatan
    Color(0xFF0EA5E9), // Sky    — Lainnya
    Color(0xFF16A34A), // Green  — spare
    Color(0xFFEC4899), // Pink   — spare
  ];
}
