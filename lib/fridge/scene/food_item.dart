import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../widgets/basics.dart';

/// A tappable food on a shelf: its contact shadow and its stage art.
///
/// [artKey] marks the art so the screen can measure where it sits when the
/// food flies into the sheet.
class FoodItem extends StatelessWidget {
  const FoodItem({
    super.key,
    required this.food,
    required this.active,
    required this.hidden,
    required this.artKey,
    required this.onTap,
  });

  final Food food;
  final bool active;
  final bool hidden;
  final GlobalKey artKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final f = food;
    return Positioned.fromRect(
      rect: f.box,
      child: IgnorePointer(
        ignoring: hidden || !active,
        child: Opacity(
          opacity: hidden ? 0 : 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: f.shadow.x,
                  top: f.shadow.y,
                  width: f.shadow.w,
                  height: 6,
                  child: const EllipseGlow(color: Color.fromRGBO(0, 0, 0, 0.32)),
                ),
                Positioned.fromRect(
                  rect: shelfArtRect(f),
                  child: KeyedSubtree(
                    key: artKey,
                    child: StageStack(stageLayers(f, 0)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
