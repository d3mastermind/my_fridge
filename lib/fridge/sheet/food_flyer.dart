import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../design.dart';
import '../widgets/basics.dart';

/// One flight of a food between its shelf and the sheet.
class Flight {
  const Flight({
    required this.food,
    required this.from,
    required this.to,
    required this.start,
    required this.end,
    required this.back,
  });

  final Food food;
  final Rect from;
  final Rect to;

  /// Stage layers shown at take-off; on the way back they fade to [end].
  final List<StageLayer> start;
  final List<StageLayer> end;
  final bool back;
}

/// The food in flight: a 600 ms arc (lifted 26 on the way out) between
/// [Flight.from] and [Flight.to], positioned on the canvas.
class FoodFlyer extends StatefulWidget {
  const FoodFlyer({super.key, required this.flight, required this.onEnd});
  final Flight flight;
  final VoidCallback onEnd;

  @override
  State<FoodFlyer> createState() => _FoodFlyerState();
}

class _FoodFlyerState extends State<FoodFlyer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onEnd();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.flight;
    final a = f.from, d = f.to;
    final mid = Rect.fromLTWH(
      (a.left + d.left) / 2,
      (a.top + d.top) / 2 - (f.back ? 0 : 26),
      (a.width + d.width) / 2,
      (a.height + d.height) / 2,
    );
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final p = Ease.out.transform(_c.value);
        final rect = p < 0.55
            ? Rect.lerp(a, mid, p / 0.55)!
            : Rect.lerp(mid, d, (p - 0.55) / 0.45)!;
        final fade = f.back ? 1 - Curves.easeInOut.transform(_c.value) : 1.0;
        return Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                StageStack(f.end),
                Opacity(opacity: fade, child: StageStack(f.start)),
              ],
            ),
          ),
        );
      },
    );
  }
}
