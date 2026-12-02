import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import 'model/food.dart';

/// The scene is designed on a 388 x 820 grid. Every size and position in the
/// app is in those design units, and the whole scene is scaled uniformly
/// to the phone (see [DesignCanvas]).
const double kDeviceW = 388;
const double kDeviceH = 820;

/// Fridge body, centred horizontally on the closed fridge.
const double kFridgeW = 272;
const double kFridgeH = 546;
const double kFridgeTop = 142;
const double kFridgeLeftClosed = 59;
const double kFridgeLeftOpen = 18;

/// Inside cavity, relative to the fridge.
const double kInsideInset = 10;
const double kInsideW = 252;
const double kInsideH = 526;

/// Door swing, in degrees, and the perspective's viewing distance.
const double kOpenAngle = 115;
const double kPerspective = 1600;
const double kDoorThickness = 16;

/// Crisper drawers, relative to the inside.
const double kDrawerTop = 405.5;
const double kDrawerW = 120;
const double kDrawerH = 90;

/// The design grid fitted to a screen.
///
/// The canvas keeps the grid's scale but grows along whichever axis the phone
/// is longer, with the 388 x 820 "device" area centred in it.
class DesignCanvas {
  factory DesignCanvas.fit(Size screen) {
    final scale = math.min(screen.width / kDeviceW, screen.height / kDeviceH);
    return DesignCanvas._(scale, screen / scale);
  }

  DesignCanvas._(this.scale, this.size)
    : device = Offset((size.width - kDeviceW) / 2, (size.height - kDeviceH) / 2);

  /// Screen points per design unit.
  final double scale;

  /// The whole screen, in design units.
  final Size size;

  /// Top-left of the 388 x 820 device area on the canvas.
  final Offset device;
}

/// The app's colours.
abstract final class Palette {
  static const ink = Color(0xFF111827);
  static const navy = Color(0xFF1B2A4E);
  static const grey = Color(0xFF6B7280);
  static const faded = Color(0xFF8A92A0);
  static const today = Color(0xFFC65A4E);
  static const soon = Color(0xFFF0A73A);
  static const fine = Color(0xFF9CA3B0);
  static const backgroundTop = Color(0xFFFBFBFC);
  static const backgroundBottom = Color(0xFFE9EBEF);

  /// The shadow colour, a deep navy, at [alpha].
  static Color shadow(double alpha) => Color.fromRGBO(15, 23, 41, alpha);

  static Color urgency(Urgency urgency) => switch (urgency) {
    Urgency.today => today,
    Urgency.soon => soon,
    Urgency.fine => fine,
  };
}

/// Easing curves.
abstract final class Ease {
  /// A quick start and a long, soft landing: sheet, drawers, flyer, toast.
  static const out = Cubic(0.22, 1, 0.36, 1);

  /// Slow in and out: the door opening or closing on a tap.
  static const door = Cubic(0.45, 0, 0.2, 1);
}

/// Inter at [size], tracked slightly tight.
TextStyle inter(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = Palette.ink,
  double letterSpacing = -0.256,
  double? height,
  bool tabular = false,
}) => TextStyle(
  fontFamily: 'Inter',
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: letterSpacing,
  height: height,
  fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
);
