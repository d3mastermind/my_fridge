import 'package:flutter/material.dart';

import '../design.dart';
import '../model/ageing.dart';
import '../widgets/primitives.dart';

/// One trip of a food between its shelf and the sheet, in canvas coordinates.
class Flight {
  const Flight({
    required this.from,
    required this.to,
    required this.fromLayers,
    required this.toLayers,
    required this.returning,
  });

  final Rect from;
  final Rect to;

  /// The food's stage images at take-off and on landing. They differ only on
  /// the way back, when an aged-up food turns fresh again as it returns.
  final List<StageLayer> fromLayers;
  final List<StageLayer> toLayers;

  /// Whether the food is going back to the fridge.
  final bool returning;
}

/// The food in flight: a 600 ms arc that lifts on the way out, through a
/// midpoint reached 55% of the way along.
class FoodFlyer extends StatefulWidget {
  const FoodFlyer({super.key, required this.flight, required this.onLanded});

  final Flight flight;
  final VoidCallback onLanded;

  @override
  State<FoodFlyer> createState() => _FoodFlyerState();
}

class _FoodFlyerState extends State<FoodFlyer> with SingleTickerProviderStateMixin {
  static const _lift = 26.0;
  static const _midpoint = 0.55;

  late final AnimationController _progress =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) widget.onLanded();
        })
        ..forward();

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flight = widget.flight;
    final from = flight.from;
    final to = flight.to;
    final mid = Rect.lerp(from, to, 0.5)!.translate(0, flight.returning ? 0 : -_lift);

    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) {
        final t = Ease.out.transform(_progress.value);
        final rect = t < _midpoint
            ? Rect.lerp(from, mid, t / _midpoint)!
            : Rect.lerp(mid, to, (t - _midpoint) / (1 - _midpoint))!;
        final takeOffOpacity = flight.returning
            ? 1 - Curves.easeInOut.transform(_progress.value)
            : 1.0;
        return Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                StageStack(flight.toLayers),
                Opacity(opacity: takeOffOpacity, child: StageStack(flight.fromLayers)),
              ],
            ),
          ),
        );
      },
    );
  }
}
