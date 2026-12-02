import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../model/ageing.dart';

/// An elliptical radial fade from [color] at the centre to transparent at the
/// edges.
class EllipseGlow extends StatelessWidget {
  const EllipseGlow({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    // A circular gradient stretched to the box makes the ellipse.
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.square(
        dimension: 100,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(radius: 0.5, colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      ),
    );
  }
}

/// An asset image filling its box at [opacity].
class LayerImage extends StatelessWidget {
  const LayerImage(this.asset, {super.key, this.opacity = 1, this.fit = BoxFit.fill});

  final String asset;
  final double opacity;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    // Fades by modulating with translucent white rather than through
    // Image.opacity: a new constant opacity animation doesn't repaint the
    // image, which froze the ruler's cross-fade.
    return Image.asset(
      asset,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      color: opacity >= 1 ? null : Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0)),
      colorBlendMode: BlendMode.modulate,
    );
  }
}

/// Stage images stacked to fill the box, cross-fading between stages.
class StageStack extends StatelessWidget {
  const StageStack(this.layers, {super.key});

  final List<StageLayer> layers;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final layer in layers)
          LayerImage(layer.asset, opacity: layer.opacity, key: ValueKey(layer.asset)),
      ],
    );
  }
}

/// An image with a soft shadow that follows its outline.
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
    final image = Image.asset(
      asset,
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        // A blurred silhouette of the image, tinted [color], underneath it.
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
              child: image,
            ),
          ),
        ),
        image,
      ],
    );
  }
}
