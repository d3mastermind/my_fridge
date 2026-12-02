import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design.dart';
import '../model/ageing.dart';
import '../model/food.dart';
import '../widgets/primitives.dart';
import 'day_ruler.dart';

/// The bottom sheet for one food: its picture, how it's doing, and a ruler to
/// see how it will be doing over the next few days.
///
/// The day picked on the ruler lives in [days], which the screen also reads to
/// fly the food back at the age it was left at.
class FoodSheet extends StatelessWidget {
  const FoodSheet({
    super.key,
    required this.food,
    required this.landed,
    required this.days,
    required this.onClose,
    required this.onCta,
  });

  static const height = 483.0;

  /// Where the food's picture sits, relative to the sheet's 388-wide content
  /// (which is centred on wider screens). The flying food lands here.
  static const spriteRect = Rect.fromLTWH(109, 62, 170, 170);

  final Food food;

  /// Whether the flying food has arrived; the picture stays hidden until then.
  final bool landed;
  final ValueNotifier<double> days;
  final VoidCallback onClose;
  final VoidCallback onCta;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        boxShadow: [
          BoxShadow(color: Palette.shadow(0.12), offset: const Offset(0, -10), blurRadius: 40),
        ],
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: kDeviceW,
          height: height,
          child: ValueListenableBuilder<double>(
            valueListenable: days,
            builder: (context, daysAhead, _) => _content(daysAhead),
          ),
        ),
      ),
    );
  }

  Widget _content(double daysAhead) {
    final stage = stageIndexAt(food, math.max(0.0, daysAhead));
    final best = bestDay(food);
    final opacities = {
      for (final layer in stageLayers(food, daysAhead)) layer.asset: layer.opacity,
    };

    return Stack(
      children: [
        const Positioned(top: 10, left: (kDeviceW - 40) / 2, child: _Grabber()),
        const Positioned(
          left: 129,
          top: 223,
          width: 130,
          height: 14,
          child: EllipseGlow(color: Color.fromRGBO(15, 23, 41, 0.16)),
        ),
        Positioned.fromRect(
          rect: spriteRect,
          child: Opacity(
            opacity: landed ? 1 : 0,
            // All five stages stay mounted so scrubbing never waits on a decode.
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (var i = 0; i < Food.stageCount; i++)
                  LayerImage(
                    food.stageAsset(i),
                    fit: BoxFit.contain,
                    opacity: opacities[food.stageAsset(i)] ?? 0,
                  ),
              ],
            ),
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
                    Text(food.name, style: inter(17, weight: FontWeight.w600)),
                    _CloseButton(onTap: onClose),
                  ],
                ),
              ),
              // Room for the picture.
              const SizedBox(height: 192),
              SizedBox(height: 21, child: _status(stage, daysAhead)),
              const SizedBox(height: 4),
              SizedBox(
                height: 18,
                child: Text(
                  food.tips[stage],
                  style: inter(
                    13,
                    weight: FontWeight.w500,
                    color: Palette.grey,
                    letterSpacing: -0.13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: DayRuler.height,
                child: DayRuler(days: days, bestDay: best),
              ),
              const SizedBox(height: 12),
              _PressableButton(
                label: eatToday(food, daysAhead)
                    ? 'Eat it today'
                    : 'Remind me ${weekdayIn(best.toDouble())}',
                onTap: onCta,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// "● Ripening ······ Friday"
  Widget _status(int stage, double daysAhead) {
    final dotColor = switch (stage) {
      3 => Palette.soon,
      4 => Palette.today,
      _ => Palette.navy,
    };
    return Row(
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
              color: stage == Food.stageCount - 1 ? Palette.faded : Palette.ink,
            ),
            child: Text(food.stages[stage]),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          daysAhead < 0.5 ? 'Today' : weekdayIn(daysAhead),
          style: inter(
            13,
            weight: FontWeight.w500,
            color: Palette.grey,
            letterSpacing: 0,
            tabular: true,
          ),
        ),
      ],
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 5,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E8EB),
        borderRadius: BorderRadius.circular(2.5),
      ),
    );
  }
}

/// The navy call-to-action, which dips slightly while pressed.
class _PressableButton extends StatefulWidget {
  const _PressableButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  bool _pressed = false;

  void _setPressed(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 100),
          child: Container(
            height: 47,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.navy,
              borderRadius: BorderRadius.circular(23.5),
            ),
            child: Text(
              widget.label,
              style: inter(14, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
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
    final paint = Paint()
      ..color = Palette.ink
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(1, 1), Offset(size.width - 1, size.height - 1), paint)
      ..drawLine(Offset(size.width - 1, 1), Offset(1, size.height - 1), paint);
  }

  @override
  bool shouldRepaint(_CrossPainter oldDelegate) => false;
}
