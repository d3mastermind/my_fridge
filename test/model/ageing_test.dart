import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_fridge/fridge/model/ageing.dart';
import 'package:my_fridge/fridge/model/catalog.dart';
import 'package:my_fridge/fridge/model/food.dart';

void main() {
  final bread = foodById('bread'); // 0 days old
  final avocado = foodById('avocado'); // 2 days old
  final lettuce = foodById('lettuce'); // 4 days old

  group('stageAt', () {
    test('starts from the age the food already has', () {
      expect(stageAt(bread, 0), 0);
      expect(stageAt(avocado, 0), 1);
    });

    test('moves on one stage every two days', () {
      expect(stageAt(bread, 3), 1.5);
    });

    test('stops at the last stage', () {
      expect(stageAt(lettuce, 8), Food.stageCount - 1);
    });
  });

  group('stageIndexAt', () {
    test('rounds to the nearest day before picking a stage', () {
      expect(stageIndexAt(bread, 1.4), 0);
      expect(stageIndexAt(bread, 1.5), 1);
    });

    test('never goes past the last stage', () {
      expect(stageIndexAt(lettuce, 8), Food.stageCount - 1);
    });
  });

  group('bestDay', () {
    test('counts down to stage 2', () {
      expect(bestDay(bread), 4);
      expect(bestDay(avocado), 2);
      expect(bestDay(lettuce), 0);
    });

    test('is today for food already past its best', () {
      expect(bestDay(_foodAged(7)), 0);
    });
  });

  group('eatToday', () {
    test('when today is the best day', () {
      expect(eatToday(lettuce, 0), isTrue);
    });

    test('not while the best day is still ahead', () {
      expect(eatToday(avocado, 0), isFalse);
    });

    test('when looking far enough ahead that it has gone off', () {
      expect(eatToday(avocado, 8), isTrue);
    });
  });

  group('crossFade', () {
    test('fades the next stage in, then the current one out', () {
      expect(crossFade(0), (1.0, 0.0));
      expect(crossFade(0.25), (1.0, 0.5));
      expect(crossFade(0.5), (1.0, 1.0));
      expect(crossFade(0.75), (0.5, 1.0));
      expect(crossFade(1), (0.0, 1.0));
    });
  });

  group('stageLayers', () {
    test('shows a single image on a whole stage', () {
      final layers = stageLayers(bread, 0);
      expect(layers.map((l) => (l.asset, l.opacity)), [('assets/stages/bread-0.webp', 1.0)]);
    });

    test('blends into the next stage between stages', () {
      final layers = stageLayers(bread, 1);
      expect(layers.map((l) => l.asset), [
        'assets/stages/bread-0.webp',
        'assets/stages/bread-1.webp',
      ]);
    });

    test('treats the past as today', () {
      final past = stageLayers(bread, -3).map((l) => (l.asset, l.opacity));
      final today = stageLayers(bread, 0).map((l) => (l.asset, l.opacity));
      expect(past, today);
    });

    test('holds on the last stage', () {
      expect(stageLayers(lettuce, 8).map((l) => l.asset), ['assets/stages/lettuce-4.webp']);
    });
  });

  group('weekdayIn', () {
    final wednesday = DateTime(2026, 12, 2);

    test('names the day', () {
      expect(weekdayIn(0, from: wednesday), 'Wednesday');
      expect(weekdayIn(2, from: wednesday), 'Friday');
      expect(weekdayIn(5, from: wednesday), 'Monday');
    });

    test('rounds part days', () {
      expect(weekdayIn(1.6, from: wednesday), 'Friday');
    });

    test('abbreviates', () {
      expect(weekdayIn(2, short: true, from: wednesday), 'Fri');
    });
  });
}

Food _foodAged(int age) => Food(
  id: 'test',
  name: 'Test',
  box: Rect.zero,
  art: Rect.zero,
  shadow: const FoodShadow(0, 0, 0),
  tag: const FoodTag(0, 0, 0, '', Urgency.fine),
  sprite: const SpriteShape(1, Rect.fromLTRB(0, 0, 1, 1)),
  age: age,
  stages: const [],
  tips: const [],
);
