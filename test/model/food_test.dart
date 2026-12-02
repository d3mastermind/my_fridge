import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_fridge/fridge/model/catalog.dart';
import 'package:my_fridge/fridge/model/food.dart';

void main() {
  group('SpriteShape.containIn', () {
    const square = Rect.fromLTWH(10, 10, 100, 100);

    test('fits a wide image to the width, centred vertically', () {
      const wide = SpriteShape(2, Rect.fromLTRB(0, 0, 1, 1));
      expect(wide.containIn(square), const Rect.fromLTWH(10, 35, 100, 50));
    });

    test('fits a tall image to the height, centred horizontally', () {
      const tall = SpriteShape(0.5, Rect.fromLTRB(0, 0, 1, 1));
      expect(tall.containIn(square), const Rect.fromLTWH(35, 10, 50, 100));
    });
  });

  group('Food.artImageRect', () {
    for (final food in foods) {
      test('places the visible part of ${food.id} inside its art box, on the bottom', () {
        final image = food.artImageRect;
        final content = food.sprite.content;
        final visible = Rect.fromLTRB(
          image.left + content.left * image.width,
          image.top + content.top * image.height,
          image.left + content.right * image.width,
          image.top + content.bottom * image.height,
        );
        const tolerance = 1e-9;

        expect(visible.bottom, moreOrLessEquals(food.art.bottom, epsilon: tolerance));
        expect(visible.center.dx, moreOrLessEquals(food.art.center.dx, epsilon: tolerance));
        expect(visible.width, lessThanOrEqualTo(food.art.width + tolerance));
        expect(visible.height, lessThanOrEqualTo(food.art.height + tolerance));
        // It fills the art box one way or the other.
        final fillsWidth = (visible.width - food.art.width).abs() < tolerance;
        final fillsHeight = (visible.height - food.art.height).abs() < tolerance;
        expect(fillsWidth || fillsHeight, isTrue);
      });
    }
  });

  group('catalog', () {
    test('food ids are unique', () {
      final ids = foods.map((f) => f.id);
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('every food has a label and a tip for each stage', () {
      for (final food in foods) {
        expect(food.stages, hasLength(Food.stageCount), reason: food.id);
        expect(food.tips, hasLength(Food.stageCount), reason: food.id);
      }
    });

    test('each drawer holds exactly one food', () {
      for (final side in DrawerSide.values) {
        expect(foods.where((f) => f.drawer == side), hasLength(1), reason: side.name);
      }
    });

    test('every stage image is bundled', () {
      for (final asset in allStageAssets) {
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    });

    test('the note lists foods in the fridge', () {
      expect(noteFoods.map((f) => f.name), ['Lettuce', 'Avocado', 'Apple', 'Strawberries']);
    });
  });
}
