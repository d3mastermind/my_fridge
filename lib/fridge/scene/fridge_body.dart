import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../design.dart';
import '../widgets/basics.dart';
import 'food_item.dart';

/// The cabinet, feet, floor shadow and everything inside the fridge (shelves,
/// foods, tags, crisper drawers, lamp and shading). The door is drawn on top
/// separately.
class FridgeBody extends StatelessWidget {
  const FridgeBody({
    super.key,
    required this.angle,
    required this.openDrawer,
    required this.hiddenFoodId,
    required this.artKeys,
    required this.onFoodTap,
    required this.onDrawer,
  });

  final double angle;
  final DrawerSide? openDrawer;
  final String? hiddenFoodId;
  final Map<String, GlobalKey> artKeys;
  final ValueChanged<Food> onFoodTap;

  /// Pull a drawer out, or push it back in with null.
  final ValueChanged<DrawerSide?> onDrawer;

  bool get _lit => angle > 5;
  bool get _active => angle > 103;
  double get _open => (angle / kOpenAngle).clamp(0.0, 1.0).toDouble();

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
                colors: [Color(0xFFE3E6EB), Color(0xFFF7F8FA), Color(0xFFF7F8FA), Color(0xFFDDE1E7)],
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
    final shelf = foods.where((f) => f.drawer == null);
    final closed = DrawerSide.values.where((s) => s != openDrawer);
    return [
      const Positioned.fill(child: LayerImage('assets/img/interior.webp', fit: BoxFit.cover)),
      for (final f in shelf)
        FoodItem(
          food: f,
          active: _active,
          hidden: hiddenFoodId == f.id,
          artKey: artKeys[f.id]!,
          onTap: () => onFoodTap(f),
        ),
      const Positioned.fill(
        child: IgnorePointer(child: LayerImage('assets/img/shelf-fronts.webp', fit: BoxFit.cover)),
      ),
      for (final f in shelf) FoodTagChip(f.tag),
      for (final s in DrawerSide.values) _cavity(s),
      for (final s in closed) _drawer(s),
      if (openDrawer != null) ...[
        // Tap anywhere else inside to push the drawer back.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onDrawer(null),
          ),
        ),
        _drawer(openDrawer!),
      ],
      // Lamp glow, ajar shadow and the dark shade the light switches off.
      Positioned(
        left: 40,
        top: -30,
        width: 172,
        height: 110,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: _lit ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.ease,
            child: const EllipseGlow(color: Color.fromRGBO(255, 255, 255, 0.9)),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: 1 - _open,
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
            opacity: _lit ? 0 : 1,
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

  double _slotLeft(DrawerSide s) => s == DrawerSide.left ? 2 : 130;

  Widget _cavity(DrawerSide s) => Positioned(
        left: _slotLeft(s),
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

  Widget _drawer(DrawerSide s) {
    final food = foods.firstWhere((f) => f.drawer == s);
    final out = openDrawer == s;
    // The drawer's art is a window onto full-size layers of the inside
    // (CSS background-size 210.08% 584.8%, background-position x% 92.94%).
    final px = s == DrawerSide.left ? 0.0153 : 0.9856;
    final layerRect = Rect.fromLTWH(
      (kDrawerW - kInsideW) * px,
      (kDrawerH - kInsideH) * 0.9294,
      kInsideW,
      kInsideH,
    );
    Widget layer(String asset) => Positioned.fill(
          child: IgnorePointer(
            child: ClipRect(
              child: Stack(
                clipBehavior: Clip.none,
                children: [Positioned.fromRect(rect: layerRect, child: LayerImage(asset))],
              ),
            ),
          ),
        );

    return Positioned(
      key: ValueKey(s),
      left: _slotLeft(s),
      top: kDrawerTop,
      width: kDrawerW,
      height: kDrawerH,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: out ? 1 : 0),
        duration: const Duration(milliseconds: 450),
        curve: Ease.out,
        builder: (context, p, child) => Transform(
          alignment: Alignment.topCenter,
          transform: Matrix4.translationValues(0, 22 * p, 0)..scaleByDouble(1 + 0.14 * p, 1 + 0.14 * p, 1, 1),
          child: child,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            layer('assets/img/interior.webp'),
            FoodItem(
              food: food,
              active: _active && out,
              hidden: hiddenFoodId == food.id,
              artKey: artKeys[food.id]!,
              onTap: () => onFoodTap(food),
            ),
            layer('assets/img/drawer-front.webp'),
            FoodTagChip(food.tag),
            if (_active && !out)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onDrawer(s),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
