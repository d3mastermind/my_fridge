import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../design.dart';

/// An elliptical radial fade: [color] at the centre to transparent at the
/// edges (CSS `radial-gradient(50% 50%, color, transparent)`).
class EllipseGlow extends StatelessWidget {
  const EllipseGlow({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.square(
        dimension: 100,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 0.5,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

/// A stage image that fills its box, at [opacity].
class LayerImage extends StatelessWidget {
  const LayerImage(this.asset, {super.key, this.opacity = 1, this.fit = BoxFit.fill});
  final String asset;
  final double opacity;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    // Fade by modulating with white at [opacity] rather than Image.opacity:
    // swapping in a new constant opacity animation doesn't repaint the image,
    // which froze the ruler's cross-fade.
    return Image.asset(
      asset,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      color: opacity >= 1 ? null : Color.fromRGBO(255, 255, 255, opacity.clamp(0.0, 1.0)),
      colorBlendMode: BlendMode.modulate,
    );
  }
}

/// A stack of cross-fading stage layers filling the box.
class StageStack extends StatelessWidget {
  const StageStack(this.layers, {super.key, this.fit = BoxFit.fill});
  final List<StageLayer> layers;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final l in layers)
          LayerImage(l.asset, opacity: l.opacity, fit: fit, key: ValueKey(l.asset)),
      ],
    );
  }
}

/// Image with a soft drop shadow that follows its alpha (CSS `drop-shadow`).
class ShadowedImage extends StatelessWidget {
  const ShadowedImage(
    this.asset, {
    super.key,
    this.offset = const Offset(0, 3),
    this.blur = 3,
    this.color = const Color.fromRGBO(15, 23, 41, 0.18),
  });

  final String asset;
  final Offset offset;
  final double blur;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      asset,
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.medium,
    );
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Transform.translate(
          offset: offset,
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: blur / 2,
              sigmaY: blur / 2,
              tileMode: TileMode.decal,
            ),
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              child: img,
            ),
          ),
        ),
        img,
      ],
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
      width: tag.w,
      height: 15,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.only(left: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(color: C.shadow(0.18), offset: const Offset(0, 1), blurRadius: 3),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(color: C.tone(tag.tone), shape: BoxShape.circle),
              ),
              const SizedBox(width: 2.5),
              Text(
                tag.text,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: inter(8.5, weight: FontWeight.w600, color: C.navy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
