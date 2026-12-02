import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import 'data/foods.dart';

/// The page was drawn on a 388 x 820 grid; everything below is in those units
/// and the whole scene is scaled uniformly to the phone.
const double kDeviceW = 388;
const double kDeviceH = 820;

/// Fridge body.
const double kFridgeW = 272;
const double kFridgeH = 546;
const double kFridgeTop = 142;

/// Inside cavity (relative to the fridge).
const double kInsideInset = 10;
const double kInsideW = 252;
const double kInsideH = 526;

/// Door swing.
const double kOpenAngle = 115;
const double kPerspective = 1600;
const double kDoorThickness = 16;

/// Crisper drawers (relative to the inside).
const double kDrawerTop = 405.5;
const double kDrawerW = 120;
const double kDrawerH = 90;

/// Sheet.
const double kSheetH = 483;
const double kSpriteSize = 170;
const double kSpriteLeft = 109;
const double kSpriteTopInSheet = 62;

/// Colours.
abstract final class C {
  static const ink = Color(0xFF111827);
  static const navy = Color(0xFF1B2A4E);
  static const grey = Color(0xFF6B7280);
  static const today = Color(0xFFC65A4E);
  static const soon = Color(0xFFF0A73A);
  static const fine = Color(0xFF9CA3B0);
  static const bgTop = Color(0xFFFBFBFC);
  static const bgBottom = Color(0xFFE9EBEF);

  /// rgba(15, 23, 41, a) — the page's shadow colour.
  static Color shadow(double a) => Color.fromRGBO(15, 23, 41, a);

  static Color tone(Tone t) => switch (t) {
        Tone.today => today,
        Tone.soon => soon,
        Tone.fine => fine,
      };
}

/// Easing curves from the page's CSS.
abstract final class Ease {
  /// cubic-bezier(.22, 1, .36, 1): sheet, drawers, flyer, toast.
  static const out = Cubic(0.22, 1, 0.36, 1);

  /// cubic-bezier(.45, 0, .2, 1): door tap open/close.
  static const door = Cubic(0.45, 0, 0.2, 1);
}

/// Inter with the page's tight tracking (-0.016rem).
TextStyle inter(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = C.ink,
  double letterSpacing = -0.256,
  double? height,
  bool tabular = false,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
