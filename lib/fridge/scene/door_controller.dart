import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../design.dart';

/// Drives the door's swing.
///
/// Dragging turns the door 0.44° per design unit, rubber-banding past shut and
/// fully open. Letting go throws it with a spring toward whichever end it is
/// heading for; a tap eases it there instead. The controller also drives the
/// handle's press and its first-launch wiggle.
///
/// All positions are in design units.
class DoorController extends ChangeNotifier {
  DoorController({required TickerProvider vsync})
    : _swing = AnimationController.unbounded(vsync: vsync),
      _press = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 120)),
      _wiggle = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 800)) {
    // The spring may overshoot shut a little; let it, but not by much.
    _swing.addListener(() => _setAngle(math.max(-2, _swing.value)));
    _press.addListener(notifyListeners);
    _wiggle.addListener(notifyListeners);
  }

  static const _degreesPerUnit = 0.44;
  static const _rubberBand = 0.3;
  static const _spring = SpringDescription(mass: 1, stiffness: 70, damping: 16);
  static final _wiggleOffset = TweenSequence<double>([
    for (final (from, to) in const [(0.0, 6.0), (6.0, -2.0), (-2.0, 3.0), (3.0, 0.0)])
      TweenSequenceItem(
        tween: Tween(begin: from, end: to).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
  ]);

  final AnimationController _swing;
  final AnimationController _press;
  final AnimationController _wiggle;
  double _angle = 0;
  double _target = 0;
  _Drag? _drag;

  /// Jump straight to the end of every swing (the platform's reduce-motion
  /// setting).
  bool reduceMotion = false;

  /// Degrees open: 0 when shut, [kOpenAngle] when fully open.
  double get angle => _angle;

  /// Whether the door is open, or on its way there.
  bool get isOpen => _target == kOpenAngle;

  /// How far open, from 0 (shut) to 1 (fully open).
  double get openness => (_angle / kOpenAngle).clamp(0.0, 1.0);

  /// The light inside comes on as soon as the door leaves the frame.
  bool get isLit => _angle > 5;

  /// The food can be reached once the door is all but fully open.
  bool get insideReachable => _angle > 103;

  /// How far the held handle has lifted toward the finger, 0..1.
  double get handlePress => Curves.easeOut.transform(_press.value);

  /// The handle's sideways offset during the wiggle.
  double get handleWiggle => _wiggle.isAnimating ? _wiggleOffset.evaluate(_wiggle) : 0;

  void toggle() => _swingTo(isOpen ? 0 : kOpenAngle);

  /// Nudges the handle to show that it moves.
  void wiggle() {
    if (!reduceMotion && _angle == 0) _wiggle.forward(from: 0);
  }

  void dragStart(int pointer, double x, Duration time) {
    if (_drag != null) return;
    _swing.stop();
    _press.forward();
    _drag = _Drag(pointer, x, _angle, time);
  }

  void dragUpdate(int pointer, double x, Duration time) {
    final drag = _drag;
    if (drag == null || drag.pointer != pointer) return;
    final distance = x - drag.startX;
    if (distance.abs() > 3) drag.moved = true;

    var angle = drag.startAngle + _degreesPerUnit * distance;
    if (angle < 0) {
      angle *= _rubberBand;
    } else if (angle > kOpenAngle) {
      angle = kOpenAngle + (angle - kOpenAngle) * _rubberBand;
    }

    // Degrees per 60 Hz frame, whatever the display's refresh rate.
    final frames = math.max(1, (time - drag.lastTime).inMicroseconds / 16700);
    drag
      ..velocity = (x - drag.lastX) * _degreesPerUnit / frames
      ..lastX = x
      ..lastTime = time;
    _setAngle(angle);
  }

  void dragEnd(int pointer) {
    final drag = _drag;
    if (drag == null || drag.pointer != pointer) return;
    _drag = null;
    _press.reverse();
    if (!drag.moved) {
      toggle();
      return;
    }
    // Carry on in the direction of the throw, judged a few frames ahead.
    final heading = _angle + 10 * drag.velocity;
    _swingTo(heading > kOpenAngle / 2 ? kOpenAngle : 0, velocity: 60 * drag.velocity, spring: true);
  }

  void _swingTo(double target, {double velocity = 0, bool spring = false}) {
    _target = target;
    notifyListeners();
    _swing
      ..stop()
      ..value = _angle;
    if (reduceMotion) {
      _swing.value = target;
      return;
    }
    final run = spring
        ? _swing.animateWith(
            SpringSimulation(
              _spring,
              _angle,
              target,
              velocity,
              tolerance: const Tolerance(distance: 0.05, velocity: 2),
            ),
          )
        : _swing.animateTo(
            target,
            duration: Duration(milliseconds: target > _angle ? 950 : 750),
            curve: Ease.door,
          );
    // Only completes if the swing wasn't interrupted by another one.
    run.then((_) {
      _swing.value = target;
      if (target == 0) HapticFeedback.lightImpact();
    });
  }

  void _setAngle(double angle) {
    if (angle == _angle) return;
    _angle = angle;
    notifyListeners();
  }

  @override
  void dispose() {
    _swing.dispose();
    _press.dispose();
    _wiggle.dispose();
    super.dispose();
  }
}

class _Drag {
  _Drag(this.pointer, this.startX, this.startAngle, this.lastTime) : lastX = startX;

  final int pointer;
  final double startX;
  final double startAngle;
  double lastX;
  Duration lastTime;

  /// Degrees per 60 Hz frame.
  double velocity = 0;
  bool moved = false;
}
