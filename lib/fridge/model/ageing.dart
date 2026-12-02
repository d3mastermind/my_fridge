/// How a food ages over the coming days.
///
/// A food moves through [Food.stageCount] stages, one every two days, starting
/// from the [Food.age] it already has. The ruler in the food sheet picks how
/// many days ahead to look.
library;

import 'dart:math' as math;

import 'food.dart';

const _lastStage = Food.stageCount - 1;
const _daysPerStage = 2;

/// Continuous stage (0..4) [days] from now, which drives the image cross-fade.
double stageAt(Food food, double days) =>
    ((food.age + days) / _daysPerStage).clamp(0, _lastStage).toDouble();

/// Whole stage [days] from now, which picks the label, tip and dot colour.
///
/// Rounds to the nearest whole day first, so the words change half a day
/// before the picture finishes fading.
int stageIndexAt(Food food, double days) =>
    math.min(_lastStage, ((food.age + days + 0.5) / _daysPerStage).floor());

/// Days from today until the food is at its best (stage 2).
int bestDay(Food food) => math.max(0, 2 * _daysPerStage - food.age);

/// Whether the food should be eaten today rather than later.
bool eatToday(Food food, double days) =>
    stageIndexAt(food, math.max(0, days)) >= _lastStage || bestDay(food) == 0;

/// Opacities of a stage image and the next one at progress [t] (0..1) between
/// them. The next fades in over the first half, then the current one fades
/// out beneath it, so the picture never thins out mid-way.
(double current, double next) crossFade(double t) => (
  _smoothstep(((1 - t) * 2).clamp(0, 1).toDouble()),
  _smoothstep((t * 2).clamp(0, 1).toDouble()),
);

double _smoothstep(double t) => t * t * (3 - 2 * t);

/// One stage image and how opaque to draw it.
class StageLayer {
  const StageLayer(this.asset, this.opacity);

  final String asset;
  final double opacity;
}

/// The one or two stage images that show [food] [days] from now.
List<StageLayer> stageLayers(Food food, double days) {
  final stage = stageAt(food, math.max(0, days));
  final current = stage.floor();
  final next = math.min(_lastStage, current + 1);
  final (currentOpacity, nextOpacity) = crossFade(stage - current);
  return [
    StageLayer(food.stageAsset(current), currentOpacity),
    if (next != current && nextOpacity > 0) StageLayer(food.stageAsset(next), nextOpacity),
  ];
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Weekday [days] after [from] (default today): "Friday", or "Fri" if [short].
String weekdayIn(double days, {bool short = false, DateTime? from}) {
  final date = (from ?? DateTime.now()).add(Duration(days: days.round()));
  final name = _weekdays[date.weekday - 1];
  return short ? name.substring(0, 3) : name;
}
