import 'dart:math' as math;
import 'dart:ui';

/// How soon a food needs eating; colours the dot on its tag.
enum Urgency { fine, soon, today }

/// Which crisper drawer a food sits in.
enum DrawerSide { left, right }

/// The small "5 days" label under a food, in the same space as [Food.box].
class FoodTag {
  const FoodTag(this.x, this.y, this.width, this.text, this.urgency);

  final double x, y, width;
  final String text;
  final Urgency urgency;
}

/// The soft contact shadow a food casts on its shelf, relative to [Food.box].
class FoodShadow {
  const FoodShadow(this.x, this.y, this.width);

  final double x, y, width;
}

/// The shape shared by a food's five stage images.
class SpriteShape {
  const SpriteShape(this.aspect, this.content);

  /// Width / height of the image file.
  final double aspect;

  /// The visible (non-transparent) part of the image, as fractions of its
  /// width and height.
  final Rect content;

  /// The image fitted inside [bounds] and centred, keeping its aspect ratio.
  Rect containIn(Rect bounds) {
    final wide = aspect >= 1;
    final width = wide ? bounds.width : bounds.height * aspect;
    final height = wide ? bounds.width / aspect : bounds.height;
    return Rect.fromCenter(center: bounds.center, width: width, height: height);
  }
}

/// One food on a shelf or in a crisper drawer.
///
/// Geometry is in design units (see `design.dart`). [box] is relative to the
/// fridge's inside, or to its drawer for drawer foods; [art] and [shadow] are
/// relative to [box].
class Food {
  const Food({
    required this.id,
    required this.name,
    this.drawer,
    required this.box,
    required this.art,
    required this.shadow,
    required this.tag,
    required this.sprite,
    required this.age,
    required this.stages,
    required this.tips,
  });

  /// Number of ageing stages, from fresh (0) to too far gone (4).
  static const stageCount = 5;

  final String id;
  final String name;
  final DrawerSide? drawer;

  /// The food's tappable area.
  final Rect box;

  /// Where the visible part of the food is drawn.
  final Rect art;
  final FoodShadow shadow;
  final FoodTag tag;
  final SpriteShape sprite;

  /// Days the food has already aged.
  final int age;

  /// Label and tip for each stage; both have [stageCount] entries.
  final List<String> stages;
  final List<String> tips;

  String stageAsset(int stage) => 'assets/stages/$id-$stage.webp';

  /// The whole stage image, placed so its visible content fills [art] and
  /// rests on its bottom edge.
  Rect get artImageRect {
    final content = sprite.content;
    final width = math.min(art.width / content.width, art.height * sprite.aspect / content.height);
    final height = width / sprite.aspect;
    return Rect.fromLTWH(
      art.center.dx - content.center.dx * width,
      art.bottom - content.bottom * height,
      width,
      height,
    );
  }
}
