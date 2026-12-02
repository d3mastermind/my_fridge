import 'package:flutter/material.dart';

import '../design.dart';
import '../model/ageing.dart';
import '../model/food.dart';
import '../widgets/primitives.dart';

/// A tappable food: its contact shadow and its stage art, laid out in the
/// space of whatever holds it (the inside, or a drawer).
///
/// [artKey] marks the art so the screen can measure where it sits on the
/// canvas when the food flies into the sheet.
class FoodItem extends StatelessWidget {
  const FoodItem({
    super.key,
    required this.food,
    required this.enabled,
    required this.hidden,
    required this.artKey,
    required this.onTap,
  });

  final Food food;

  /// Whether the food can be tapped (the door is fully open).
  final bool enabled;

  /// Hidden while the food is in the sheet or in flight.
  final bool hidden;
  final GlobalKey artKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: food.box,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: food.name,
        child: IgnorePointer(
          ignoring: hidden || !enabled,
          child: Opacity(
            opacity: hidden ? 0 : 1,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: food.shadow.x,
                    top: food.shadow.y,
                    width: food.shadow.width,
                    height: 6,
                    child: const EllipseGlow(color: Color.fromRGBO(0, 0, 0, 0.32)),
                  ),
                  Positioned.fromRect(
                    rect: food.artImageRect,
                    child: KeyedSubtree(key: artKey, child: StageStack(stageLayers(food, 0))),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The little white "5 days" tag under a food.
class FoodTagChip extends StatelessWidget {
  const FoodTagChip(this.tag, {super.key});

  final FoodTag tag;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: tag.x,
      top: tag.y,
      width: tag.width,
      height: 15,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(color: Palette.shadow(0.18), offset: const Offset(0, 1), blurRadius: 3),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: Palette.urgency(tag.urgency),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 2.5),
              // Flexible, so text that doesn't fit (with a larger system text
              // size, say) spills past the tag instead of breaking the row.
              Flexible(
                child: Text(
                  tag.text,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: inter(8.5, weight: FontWeight.w600, color: Palette.navy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
