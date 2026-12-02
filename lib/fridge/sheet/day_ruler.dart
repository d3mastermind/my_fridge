import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../design.dart';
import '../model/ageing.dart';

/// A ruler of the next eight days, dragged sideways to look ahead.
///
/// The shown day doesn't track the finger directly: once per 60 Hz frame it
/// springs toward a target day, and on release the target snaps to the nearest
/// quarter day. The shown day is published through [days].
class DayRuler extends StatefulWidget {
  const DayRuler({super.key, required this.days, required this.bestDay});

  static const height = 92.0;
  static const maxDays = 8.0;

  final ValueNotifier<double> days;

  /// The day the food is at its best: drawn in navy, with a haptic tick as the
  /// needle crosses it.
  final int bestDay;

  @override
  State<DayRuler> createState() => _DayRulerState();
}

/// Design units between one day and the next on the ruler.
const _unitsPerDay = 52.0;

class _DayRulerState extends State<DayRuler> with SingleTickerProviderStateMixin {
  static const _frame = 1 / 60;

  late final Ticker _ticker;
  Duration? _lastTick;

  /// Time not yet stepped through, in seconds.
  double _pending = 0;

  late double _shown = widget.days.value;
  late double _target = _shown;

  /// The spring's speed, in days per frame.
  double _velocity = 0;
  ({int pointer, double startX, double startTarget})? _drag;

  @override
  void initState() {
    super.initState();
    // Created up front: creating it lazily in dispose() would look up an
    // ancestor of an element that is unmounting, which throws.
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _springTo(double target) {
    _target = target;
    if (!_ticker.isActive) {
      _lastTick = null;
      _pending = 0;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final last = _lastTick;
    _pending += last == null ? _frame : (elapsed - last).inMicroseconds / 1e6;
    _lastTick = elapsed;
    // Step at a fixed 60 Hz whatever the display's refresh rate, so the spring
    // feels the same on a 120 Hz screen, and catch up at most a few frames
    // after a stall.
    for (var steps = 0; _pending >= _frame - 1e-4 && steps < 8; steps++) {
      _pending -= _frame;
      if (_step()) {
        _ticker.stop();
        break;
      }
    }
    widget.days.value = _shown;
  }

  /// Advances the spring by one frame. Returns true once it has settled.
  bool _step() {
    _velocity = 0.62 * _velocity + (_target - _shown) * 0.18;
    final before = _shown;
    _shown += _velocity;
    final best = widget.bestDay.toDouble();
    if ((before - best) * (_shown - best) < 0) HapticFeedback.selectionClick();
    if (_velocity.abs() < 5e-4 && (_target - _shown).abs() < 0.001) {
      _shown = _target;
      return true;
    }
    return false;
  }

  void _onPointerDown(PointerDownEvent event) {
    _drag ??= (pointer: event.pointer, startX: event.localPosition.dx, startTarget: _target);
  }

  void _onPointerMove(PointerMoveEvent event) {
    final drag = _drag;
    if (drag == null || drag.pointer != event.pointer) return;
    // Dragging left looks further ahead; rubber-band past either end.
    var target = drag.startTarget - (event.localPosition.dx - drag.startX) / _unitsPerDay;
    if (target < 0) {
      target *= 0.3;
    } else if (target > DayRuler.maxDays) {
      target = DayRuler.maxDays + (target - DayRuler.maxDays) * 0.3;
    }
    _springTo(target);
  }

  void _onPointerUp(PointerEvent event) {
    final drag = _drag;
    if (drag == null || drag.pointer != event.pointer) return;
    _drag = null;
    _springTo(((_target * 4).round() / 4).clamp(0.0, DayRuler.maxDays));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: widget.days,
      builder: (context, days, _) {
        final label = _dayLabel(days);
        return Semantics(
          slider: true,
          label: 'Days from today',
          value: label,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerUp,
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _TicksPainter(days, widget.bestDay))),
                  Positioned(top: 0, left: 0, right: 0, child: Center(child: _DayPill(label))),
                  const Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 56,
                    child: _EdgeFade(fromLeft: true),
                  ),
                  const Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 56,
                    child: _EdgeFade(fromLeft: false),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "Today", or "Fri · in 3 days".
String _dayLabel(double days) {
  if (days < 0.5) return 'Today';
  final whole = days.round();
  return '${weekdayIn(days, short: true)} · in $whole day${whole == 1 ? '' : 's'}';
}

class _DayPill extends StatelessWidget {
  const _DayPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 25,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: Palette.navy, borderRadius: BorderRadius.circular(12.5)),
      child: Align(
        widthFactor: 1,
        child: Text(
          label,
          style: inter(
            12,
            weight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0,
            tabular: true,
          ),
        ),
      ),
    );
  }
}

/// Fades the ticks out toward one edge of the ruler.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.fromLeft});

  final bool fromLeft;

  @override
  Widget build(BuildContext context) {
    const opaque = Colors.white;
    const clear = Color(0x00FFFFFF);
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: fromLeft ? const [opaque, clear] : const [clear, opaque],
          ),
        ),
      ),
    );
  }
}

/// A tick every quarter day over [DayRuler.maxDays], taller near the needle,
/// with the best day in navy; then the needle itself, in the middle.
class _TicksPainter extends CustomPainter {
  _TicksPainter(this.days, this.bestDay);

  final double days;
  final int bestDay;

  static const _baseline = 84.0;
  static const _needleTop = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final needleX = size.width / 2;
    final grey = Paint()..color = const Color(0xFFD1D6DB);
    final navy = Paint()..color = Palette.navy;

    for (var tick = 0; tick <= DayRuler.maxDays * 4; tick++) {
      final x = needleX + (tick / 4 - days) * _unitsPerDay;
      final nearness = math.max(0.0, 1 - (x - needleX).abs() / 170);
      final height = 6 + 32 * math.pow(nearness, 1.6).toDouble();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 1, _baseline - height, 2, height),
          const Radius.circular(1),
        ),
        tick == 4 * bestDay ? navy : grey,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(needleX - 1.5, _needleTop, needleX + 1.5, _baseline),
        const Radius.circular(1.5),
      ),
      navy,
    );
  }

  @override
  bool shouldRepaint(_TicksPainter old) => old.days != days || old.bestDay != bestDay;
}
