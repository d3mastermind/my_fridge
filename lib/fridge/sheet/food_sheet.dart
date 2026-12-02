import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../design.dart';
import '../widgets/basics.dart';

/// The bottom sheet for one food: its picture, how it's doing, and a ruler
/// you drag to see it age over the next 8 days.
///
/// The ruler's displayed day is published through [days] so the screen can
/// fly the food back at the age it was left at.
class FoodSheet extends StatefulWidget {
  const FoodSheet({
    super.key,
    required this.food,
    required this.landed,
    required this.days,
    required this.scale,
    required this.onClose,
    required this.onCta,
  });

  final Food food;

  /// The flying food has arrived; show the sprite.
  final bool landed;
  final ValueNotifier<double> days;

  /// Screen points per design unit.
  final double scale;
  final VoidCallback onClose;
  final VoidCallback onCta;

  @override
  State<FoodSheet> createState() => _FoodSheetState();
}

class _FoodSheetState extends State<FoodSheet> with SingleTickerProviderStateMixin {
  static const _step = 1 / 60;

  late final Ticker _ticker;
  Duration? _lastTick;
  double _acc = 0;

  /// Shown day, target day, and the smoothing velocity.
  double _y = 0, _target = 0, _w = 0;
  ({double x0, double t0, int pointer})? _drag;
  bool _ctaDown = false;

  @override
  void initState() {
    super.initState();
    // Created up front: creating it lazily in dispose() looks up an ancestor
    // of an unmounting element, which throws.
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _setTarget(double t) {
    _target = t;
    if (!_ticker.isActive) {
      _lastTick = null;
      _acc = 0;
      _ticker.start();
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == null ? _step : (elapsed - _lastTick!).inMicroseconds / 1e6;
    _lastTick = elapsed;
    _acc += dt;
    // The page eased the ruler once per 60 Hz frame; keep that pace on 120 Hz.
    var steps = 0;
    while (_acc >= _step - 1e-4 && steps < 8) {
      _acc -= _step;
      steps++;
      if (_advance()) {
        _ticker.stop();
        break;
      }
    }
    widget.days.value = _y;
  }

  /// One frame of the ruler's spring. Returns true once it has settled.
  bool _advance() {
    _w = 0.62 * _w + (_target - _y) * 0.18;
    final prev = _y;
    _y += _w;
    final best = bestDay(widget.food).toDouble();
    if ((prev - best) * (_y - best) < 0) HapticFeedback.selectionClick();
    if (_w.abs() < 5e-4 && (_target - _y).abs() < 0.001) {
      _y = _target;
      return true;
    }
    return false;
  }

  void _onDown(PointerDownEvent e) {
    _drag ??= (x0: e.position.dx, t0: _target, pointer: e.pointer);
  }

  void _onMove(PointerMoveEvent e) {
    final d = _drag;
    if (d == null || d.pointer != e.pointer) return;
    var a = d.t0 - (e.position.dx - d.x0) / widget.scale / 52;
    if (a < 0) {
      a *= 0.3;
    } else if (a > 8) {
      a = 8 + (a - 8) * 0.3;
    }
    _setTarget(a);
  }

  void _onUp(PointerEvent e) {
    final d = _drag;
    if (d == null || d.pointer != e.pointer) return;
    _drag = null;
    _setTarget(((_target * 4).round() / 4).clamp(0.0, 8.0).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        boxShadow: [BoxShadow(color: C.shadow(0.12), offset: const Offset(0, -10), blurRadius: 40)],
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: kDeviceW,
          height: kSheetH,
          child: ValueListenableBuilder<double>(
            valueListenable: widget.days,
            builder: (context, m, _) => _content(m),
          ),
        ),
      ),
    );
  }

  Widget _content(double m) {
    final k = widget.food;
    final a = math.max(0.0, m);
    final j = stageAt(k, a);
    final c = j.floor();
    final n = math.min(4, c + 1);
    final (fadeOut, fadeIn) = crossFade(j - c);
    final stage = stageIndexAt(k, a);
    final best = bestDay(k);
    final eatNow = stage >= 4 || best == 0;
    final when = a < 0.5 ? 'Today' : weekdayIn(a);
    final pill = a < 0.5
        ? 'Today'
        : '${weekdayIn(a, short: true)} · in ${a.round()} day${a.round() == 1 ? '' : 's'}';

    final dotColor = switch (stage) {
      3 => C.soon,
      4 => C.today,
      _ => C.navy,
    };

    return Stack(
      children: [
        Positioned(
          top: 10,
          left: (kDeviceW - 40) / 2,
          child: Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(color: const Color(0xFFE5E8EB), borderRadius: BorderRadius.circular(2.5)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 27),
              SizedBox(
                height: 28,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(k.name, style: inter(17, weight: FontWeight.w600)),
                    _CloseButton(onTap: widget.onClose),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 190,
                child: Stack(
                  children: [
                    const Positioned(
                      left: 109,
                      top: 166,
                      width: 130,
                      height: 14,
                      child: EllipseGlow(color: Color.fromRGBO(15, 23, 41, 0.16)),
                    ),
                    Positioned(
                      left: 89,
                      top: 5,
                      width: kSpriteSize,
                      height: kSpriteSize,
                      child: Opacity(
                        opacity: widget.landed ? 1 : 0,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            for (var t = 0; t < 5; t++)
                              LayerImage(
                                k.stageAsset(t),
                                fit: BoxFit.contain,
                                opacity: t == c ? fadeOut : (t == n ? fadeIn : 0),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 21,
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: inter(
                          18,
                          weight: FontWeight.w600,
                          height: 21 / 18,
                          color: stage == 4 ? const Color(0xFF8A92A0) : C.ink,
                        ),
                        child: Text(k.stages[stage]),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      when,
                      style: inter(13, weight: FontWeight.w500, color: C.grey, letterSpacing: 0, tabular: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 18,
                child: Text(
                  k.tips[stage],
                  style: inter(13, weight: FontWeight.w500, color: C.grey, letterSpacing: -0.13),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(height: 92, child: _ruler(m, pill, best)),
              const SizedBox(height: 12),
              _cta(eatNow ? 'Eat it today' : 'Remind me ${weekdayIn(best.toDouble())}'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ruler(double m, String pill, int best) {
    return Semantics(
      slider: true,
      label: 'Days from today',
      value: pill,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onDown,
        onPointerMove: _onMove,
        onPointerUp: _onUp,
        onPointerCancel: _onUp,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _TicksPainter(m, best))),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    height: 25,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(12.5)),
                    child: Align(
                      widthFactor: 1,
                      child: Text(
                        pill,
                        style: inter(12, weight: FontWeight.w600, color: Colors.white, letterSpacing: 0, tabular: true),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 56,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.white, Color(0x00FFFFFF)]),
                    ),
                  ),
                ),
              ),
              const Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 56,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0x00FFFFFF), Colors.white]),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cta(String label) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _ctaDown = true),
      onTapUp: (_) => setState(() => _ctaDown = false),
      onTapCancel: () => setState(() => _ctaDown = false),
      onTap: widget.onCta,
      child: AnimatedScale(
        scale: _ctaDown ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 47,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(23.5)),
          child: Text(label, style: inter(14, weight: FontWeight.w600, color: Colors.white)),
        ),
      ),
    );
  }
}

/// 33 ticks (every quarter day over 8 days), taller near the needle, with the
/// best day in navy; plus the needle itself.
class _TicksPainter extends CustomPainter {
  _TicksPainter(this.m, this.best);
  final double m;
  final int best;

  @override
  void paint(Canvas canvas, Size size) {
    const centre = 174.0;
    const base = 26.0 + 58.0;
    final grey = Paint()..color = const Color(0xFFD1D6DB);
    final navy = Paint()..color = C.navy;
    for (var e = 0; e < 33; e++) {
      final i = centre + (e / 4 - m) * 52;
      final h = 6 + 32 * math.pow(math.max(0.0, 1 - (i - centre).abs() / 170), 1.6).toDouble();
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(i - 1, base - h, 2, h), const Radius.circular(1)),
        e == 4 * best ? navy : grey,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(172.5, 24, 3, 60), const Radius.circular(1.5)),
      navy,
    );
  }

  @override
  bool shouldRepaint(_TicksPainter old) => old.m != m || old.best != best;
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Close',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(color: Color(0xFFF2F5F5), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: const CustomPaint(size: Size(8, 8), painter: _CrossPainter()),
        ),
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.ink
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(1, 1), const Offset(7, 7), p)
      ..drawLine(const Offset(7, 1), const Offset(1, 7), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
