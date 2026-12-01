import 'package:flutter/material.dart';

/// TaskFlow spacing, radius and elevation tokens.
///
/// All layout dimensions must come from here so spacing stays consistent
/// across every screen (Material 3, 4dp base grid — every step below is a
/// multiple of 4).
abstract final class AppSpacing {
  /// 4 — micro gap: icon ↔ label inside badges, chips and list meta rows.
  static const double xs = 4;

  /// 8 — tight internal gap: avatar ↔ text, wrap/run spacing inside a card.
  static const double sm = 8;

  /// 12 — standard gap between sibling components (fields, rows, icons).
  static const double md = 12;

  /// 16 — component padding: cards, list tiles, inputs — also the default
  /// horizontal screen padding (see [screenH]).
  static const double lg = 16;

  /// 20 — vertical screen padding and breathing room inside a section.
  static const double xl = 20;

  /// 24 — gap between sections on a screen; primary button horizontal padding.
  static const double xxl = 24;

  /// 32 — page-level separation: top of full-screen forms, above bottom bars.
  static const double xxxl = 32;

  /// Default horizontal screen padding.
  static const EdgeInsets screenH = EdgeInsets.symmetric(horizontal: lg);

  /// Default screen padding (horizontal + vertical).
  static const EdgeInsets screen = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: xl,
  );
}

abstract final class AppRadius {
  /// 10 — small elements: badges, tags, text fields inside cards.
  static const double sm = 10;

  /// 14 — buttons, inputs, snackbars.
  static const double md = 14;

  /// 18 — cards (within the 16–20px spec).
  static const double lg = 18;

  /// 24 — bottom sheets and large containers.
  static const double xl = 24;

  /// Fully rounded (pills, avatars).
  static const double full = 999;

  static final BorderRadius card = BorderRadius.circular(lg);
  static final BorderRadius button = BorderRadius.circular(md);
  static final BorderRadius input = BorderRadius.circular(md);
  static final BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
  static final BorderRadius pill = BorderRadius.circular(full);
}

abstract final class AppElevation {
  /// Flat surfaces (default for cards — they use borders instead).
  static const double none = 0;

  /// Thin, subtle card shadow.
  static const double low = 1;

  /// Floating elements (FAB, dragged items).
  static const double medium = 3;
}
