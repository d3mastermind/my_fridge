import 'package:flutter/material.dart';

import '../design.dart';
import '../model/catalog.dart';
import '../model/food.dart';
import '../widgets/primitives.dart';
import 'food_item.dart';

/// The cabinet, its feet and floor shadow, and everything inside: shelves,
/// foods, tags, crisper drawers, the light and the shading. The door is drawn
/// over it separately.
class FridgeBody extends StatelessWidget {
  const FridgeBody({
    super.key,
    required this.lit,
    required this.reachable,
    required this.openness,
    required this.openDrawer,
    required this.hiddenFoodId,
    required this.artKeys,
    required this.onFoodTap,
    required this.onDrawer,
  });

  /// Whether the light inside is on.
  final bool lit;

  /// Whether the food and drawers can be tapped (the door is fully open).
  final bool reachable;

  /// How far the door is open, 0..1; darkens the inside near the hinge.
  final double openness;

  final DrawerSide? openDrawer;

  /// The food currently in the sheet or in flight, drawn as an empty space.
  final String? hiddenFoodId;

  /// Keys on each food's art, by food id, so the screen can measure it.
  final Map<String, GlobalKey> artKeys;
  final ValueChanged<Food> onFoodTap;

  /// Pulls a drawer out, or pushes it back in when given null.
  final ValueChanged<DrawerSide?> onDrawer;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Floor shadow and feet.
        const Positioned(
          left: -10,
          top: 542,
          width: 292,
          height: 26,
          child: EllipseGlow(color: Color.fromRGBO(15, 23, 41, 0.22)),
        ),
        for (final x in const [22.0, 224.0])
          Positioned(
            left: x,
            top: 545,
            width: 26,
            height: 10,
            child: const ColoredBox(color: Color(0xFF3B4047)),
          ),
        // Cabinet.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFE3E6EB),
                  Color(0xFFF7F8FA),
                  Color(0xFFF7F8FA),
                  Color(0xFFDDE1E7),
                ],
                stops: [0, 0.18, 0.82, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: kInsideInset,
          top: kInsideInset,
          width: kInsideW,
          height: kInsideH,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ColoredBox(
              color: const Color(0xFFE8EBF0),
              child: Stack(clipBehavior: Clip.none, children: _inside()),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _inside() {
    final closedDrawers = DrawerSide.values.where((side) => side != openDrawer);
    return [
      const Positioned.fill(child: LayerImage('assets/img/interior.webp', fit: BoxFit.cover)),
      for (final food in shelfFoods) _foodItem(food, enabled: reachable),
      // The shelves' front edges pass in front of the food.
      const Positioned.fill(
        child: IgnorePointer(child: LayerImage('assets/img/shelf-fronts.webp', fit: BoxFit.cover)),
      ),
      for (final food in shelfFoods) FoodTagChip(food.tag),
      for (final side in DrawerSide.values) _cavity(side),
      for (final side in closedDrawers) _drawer(side),
      if (openDrawer != null) ...[
        // Tapping anywhere else inside pushes the drawer back. The open drawer
        // comes after this so it sits on top.
        Positioned.fill(
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onDrawer(null)),
        ),
        _drawer(openDrawer!),
      ],
      // The lamp's glow, the shadow of the door while it's ajar, and the
      // darkness the light switches off.
      Positioned(
        left: 40,
        top: -30,
        width: 172,
        height: 110,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: lit ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.ease,
            child: const EllipseGlow(color: Color.fromRGBO(255, 255, 255, 0.9)),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: 1 - openness,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [Color.fromRGBO(15, 23, 41, 0.45), Color.fromRGBO(15, 23, 41, 0)],
                  stops: [0, 0.3],
                ),
              ),
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: lit ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            curve: Curves.ease,
            child: const ColoredBox(color: Color.fromRGBO(20, 26, 41, 0.5)),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color.fromRGBO(0, 0, 0, 0.06), width: 2),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _foodItem(Food food, {required bool enabled}) => FoodItem(
    food: food,
    enabled: enabled,
    hidden: hiddenFoodId == food.id,
    artKey: artKeys[food.id]!,
    onTap: () => onFoodTap(food),
  );

  double _slotLeft(DrawerSide side) => side == DrawerSide.left ? 2 : 130;

  /// The dark recess a drawer slides out of.
  Widget _cavity(DrawerSide side) => Positioned(
    left: _slotLeft(side),
    top: kDrawerTop,
    width: kDrawerW,
    height: kDrawerH,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF5C6370), Color(0xFF8F96A3), Color(0xFFADB5BF)],
          stops: [0, 0.6, 1],
        ),
      ),
    ),
  );

  Widget _drawer(DrawerSide side) {
    final food = foodInDrawer(side);
    final out = openDrawer == side;
    // The drawer's art is a window onto the full-size inside images, clipped
    // to the drawer and aligned so it shows the drawer's own corner of them.
    final windowX = side == DrawerSide.left ? 0.0153 : 0.9856;
    final imageRect = Rect.fromLTWH(
      (kDrawerW - kInsideW) * windowX,
      (kDrawerH - kInsideH) * 0.9294,
      kInsideW,
      kInsideH,
    );
    Widget window(String asset) => Positioned.fill(
      child: IgnorePointer(
        child: ClipRect(
          child: Stack(
            clipBehavior: Clip.none,
            children: [Positioned.fromRect(rect: imageRect, child: LayerImage(asset))],
          ),
        ),
      ),
    );

    return Positioned(
      key: ValueKey(side),
      left: _slotLeft(side),
      top: kDrawerTop,
      width: kDrawerW,
      height: kDrawerH,
      // Pulled out: forward and down, and a little larger as it nears you.
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: out ? 1 : 0),
        duration: const Duration(milliseconds: 450),
        curve: Ease.out,
        builder: (context, t, child) => Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.translationValues(0, 22 * t, 0)
            ..scaleByDouble(1 + 0.14 * t, 1 + 0.14 * t, 1, 1),
          child: child,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            window('assets/img/interior.webp'),
            _foodItem(food, enabled: reachable && out),
            window('assets/img/drawer-front.webp'),
            FoodTagChip(food.tag),
            if (reachable && !out)
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: 'Pull out the ${side.name} drawer',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onDrawer(side),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
