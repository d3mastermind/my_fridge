import 'dart:ui';

import 'food.dart';

/// Everything in the fridge. Positions and sizes are in design units (see
/// `design.dart`).
const List<Food> foods = [
  Food(
    id: 'bread',
    name: 'Bread',
    box: Rect.fromLTWH(45.5, 49, 63, 74),
    art: Rect.fromLTWH(0, 0, 63, 74),
    shadow: FoodShadow(7.5, 69.5, 48),
    tag: FoodTag(55, 124, 44, '5 days', Urgency.fine),
    sprite: SpriteShape(1.044, Rect.fromLTRB(0.1211, 0.0412, 0.8842, 0.9753)),
    age: 0,
    stages: ['Fresh', 'Soft', 'Toast it', 'Going stale', 'Too far gone'],
    tips: [
      'Still warm from the shop, nearly.',
      'Good for sandwiches.',
      'Best toasted now.',
      'Breadcrumbs, maybe.',
      _compost,
    ],
  ),
  Food(
    id: 'lemon',
    name: 'Lemon',
    box: Rect.fromLTWH(161, 71.5, 37, 51),
    art: Rect.fromLTWH(0, 0, 37, 51),
    shadow: FoodShadow(4.5, 47, 28),
    tag: FoodTag(162.5, 122, 35, '1 wk', Urgency.fine),
    sprite: SpriteShape(0.8789, Rect.fromLTRB(0.1228, 0.0421, 0.8832, 0.9763)),
    age: 0,
    stages: ['Fresh', 'Juicy', 'Still good', 'Drying out', 'Too far gone'],
    tips: [
      'Lasts a while in the cold.',
      "Zest it while it's bright.",
      'Squeeze it into something.',
      'Juice only now.',
      _compost,
    ],
  ),
  Food(
    id: 'apple',
    name: 'Apple',
    box: Rect.fromLTWH(53.5, 171, 64, 40),
    art: Rect.fromLTWH(8, -13, 48, 52),
    shadow: FoodShadow(12, 36, 40),
    tag: FoodTag(63.5, 211.5, 44, '2 days', Urgency.soon),
    sprite: SpriteShape(1.0983, Rect.fromLTRB(0.1289, 0.0838, 0.8763, 0.974)),
    age: 2,
    stages: ['Crisp', 'Sweet', 'Best now', 'Bruised', 'Too far gone'],
    tips: [
      'Lasts weeks in the cold.',
      'Great on its own.',
      'Best day to eat it.',
      'Bake it into something.',
      _compost,
    ],
  ),
  Food(
    id: 'avocado',
    name: 'Avocado',
    box: Rect.fromLTWH(156, 139, 51, 73),
    art: Rect.fromLTWH(0, 8.9, 39.2, 56.1),
    shadow: FoodShadow(1, 64, 39),
    tag: FoodTag(159.5, 211.5, 44, '2 days', Urgency.soon),
    sprite: SpriteShape(0.8632, Rect.fromLTRB(0.1189, 0.0316, 0.8841, 0.9816)),
    age: 2,
    stages: ['Firm', 'Ripening', 'Perfect', 'Soft', 'Too far gone'],
    tips: [
      'Give it a few days.',
      'Nearly there.',
      'Best day to eat it.',
      'Guacamole, quickly.',
      _compost,
    ],
  ),
  Food(
    id: 'tomato',
    name: 'Tomato',
    box: Rect.fromLTWH(40.5, 254.5, 56, 60),
    art: Rect.fromLTWH(0, -12, 56, 60),
    shadow: FoodShadow(6.5, 49, 43),
    tag: FoodTag(46.5, 314.5, 44, '5 days', Urgency.fine),
    sprite: SpriteShape(1.2141, Rect.fromLTRB(0.1237, 0.0511, 0.8763, 0.9744)),
    age: 0,
    stages: ['Firm', 'Ripe', 'Best now', 'Soft', 'Too far gone'],
    tips: ['Slices cleanly.', 'Good in a salad.', 'Best day to eat it.', 'Cook it down.', _compost],
  ),
  Food(
    id: 'strawberry',
    name: 'Strawberries',
    box: Rect.fromLTWH(162, 252, 41, 62),
    art: Rect.fromLTWH(0, -11.1, 41, 62),
    shadow: FoodShadow(5, 51.5, 31),
    tag: FoodTag(165.5, 314.5, 44, '4 days', Urgency.fine),
    sprite: SpriteShape(0.8105, Rect.fromLTRB(0.1234, 0.05, 0.8734, 0.9816)),
    age: 0,
    stages: ['Fresh', 'Ripe', 'Juiciest', 'Bruising', 'Too far gone'],
    tips: [
      'Keep them dry.',
      'Sweet already.',
      'Best day to eat them.',
      'Blend them.',
      'Compost them.',
    ],
  ),
  Food(
    id: 'lettuce',
    name: 'Lettuce',
    drawer: DrawerSide.left,
    box: Rect.fromLTWH(23.5, 2.5, 72, 73),
    art: Rect.fromLTWH(0, 0, 72, 73),
    shadow: FoodShadow(8.5, 68.5, 55),
    tag: FoodTag(38.5, 83.5, 42, 'Today', Urgency.today),
    sprite: SpriteShape(1.3058, Rect.fromLTRB(0.1316, 0.0619, 0.8684, 0.9725)),
    age: 4,
    stages: ['Crisp', 'Fresh', 'Eat today', 'Wilting', 'Too far gone'],
    tips: [
      'Snaps when you bend it.',
      'Good for a salad.',
      'Best day to eat it.',
      'Soup, not salad.',
      _compost,
    ],
  ),
  Food(
    id: 'pepper',
    name: 'Red pepper',
    drawer: DrawerSide.right,
    box: Rect.fromLTWH(33, 10, 54, 70),
    art: Rect.fromLTWH(0, 0, 54, 70),
    shadow: FoodShadow(7, 66, 40),
    tag: FoodTag(38, 83.5, 44, '6 days', Urgency.fine),
    sprite: SpriteShape(0.8947, Rect.fromLTRB(0.1206, 0.0553, 0.8765, 0.9789)),
    age: 0,
    stages: ['Crisp', 'Sweet', 'Still good', 'Going soft', 'Too far gone'],
    tips: ['Keeps well in the drawer.', 'Great raw.', 'Roast it.', 'Cook it today.', _compost],
  ),
];

const _compost = 'Compost it.';

Food foodById(String id) => foods.firstWhere((f) => f.id == id);

Food foodInDrawer(DrawerSide side) => foods.firstWhere((f) => f.drawer == side);

/// The foods on the shelves, as opposed to in the drawers.
Iterable<Food> get shelfFoods => foods.where((f) => f.drawer == null);

/// Count for the "3 to eat soon" chip in the top bar.
int get eatSoonCount => foods.where((f) => f.tag.urgency != Urgency.fine).length;

/// Rows of the "Eat this week" note on the door, most urgent first.
List<Food> get noteFoods => [for (final id in _noteIds) foodById(id)];
const _noteIds = ['lettuce', 'avocado', 'apple', 'strawberry'];

/// Every stage image, for precaching as the fridge lights up.
Iterable<String> get allStageAssets sync* {
  for (final food in foods) {
    for (var stage = 0; stage < Food.stageCount; stage++) {
      yield food.stageAsset(stage);
    }
  }
}

/// A jar or bottle standing in one of the door bins.
class DoorItem {
  const DoorItem(this.image, this.x, this.width, this.height);

  final String image;
  final double x, width, height;

  String get asset => 'assets/img/$image.webp';
}

/// The three bins on the inside of the door, top to bottom.
const List<({double top, List<DoorItem> items})> doorBins = [
  (top: 60, items: [DoorItem('door-butter', 34, 54, 34), DoorItem('door-yoghurt', 118, 41, 42)]),
  (top: 220, items: [DoorItem('door-jam', 44, 34, 54), DoorItem('door-milk', 118, 35, 83)]),
  (top: 386, items: [DoorItem('door-sauce', 50, 29, 83), DoorItem('door-milk', 121, 35, 83)]),
];
