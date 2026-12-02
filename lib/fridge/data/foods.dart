import 'dart:math' as math;
import 'dart:ui';

/// How urgent a food is, shown as the coloured dot on its tag.
enum Tone { fine, soon, today }

class FoodTag {
  const FoodTag(this.x, this.y, this.w, this.text, this.tone);
  final double x, y, w;
  final String text;
  final Tone tone;
}

class FoodShadow {
  const FoodShadow(this.x, this.y, this.w);
  final double x, y, w;
}

/// One food on a shelf (or in a crisper drawer).
///
/// All geometry is in design units (the 388 x 820 device grid of the original
/// page). [box] is relative to the fridge inside, or to the drawer for drawer
/// foods; [img], [shadow] are relative to [box].
class Food {
  const Food({
    required this.id,
    required this.name,
    this.drawer,
    required this.box,
    required this.img,
    required this.shadow,
    required this.tag,
    required this.age,
    required this.stages,
    required this.tips,
  });

  final String id;
  final String name;
  final DrawerSide? drawer;
  final Rect box;
  final Rect img;
  final FoodShadow shadow;
  final FoodTag tag;

  /// Days already aged; stages advance every 2 days.
  final int age;
  final List<String> stages;
  final List<String> tips;

  String stageAsset(int stage) => 'assets/stages/$id-$stage.webp';
}

enum DrawerSide { left, right }

Rect _r(double x, double y, double w, double h) => Rect.fromLTWH(x, y, w, h);

const _compost = 'Compost it.';

final List<Food> foods = [
  Food(
    id: 'bread',
    name: 'Bread',
    box: _r(45.5, 49, 63, 74),
    img: _r(0, 0, 63, 74),
    shadow: const FoodShadow(7.5, 69.5, 48),
    tag: const FoodTag(55, 124, 44, '5 days', Tone.fine),
    age: 0,
    stages: const ['Fresh', 'Soft', 'Toast it', 'Going stale', 'Too far gone'],
    tips: const [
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
    box: _r(161, 71.5, 37, 51),
    img: _r(0, 0, 37, 51),
    shadow: const FoodShadow(4.5, 47, 28),
    tag: const FoodTag(162.5, 122, 35, '1 wk', Tone.fine),
    age: 0,
    stages: const ['Fresh', 'Juicy', 'Still good', 'Drying out', 'Too far gone'],
    tips: const [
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
    box: _r(53.5, 171, 64, 40),
    img: _r(8, -13, 48, 52),
    shadow: const FoodShadow(12, 36, 40),
    tag: const FoodTag(63.5, 211.5, 44, '2 days', Tone.soon),
    age: 2,
    stages: const ['Crisp', 'Sweet', 'Best now', 'Bruised', 'Too far gone'],
    tips: const [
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
    box: _r(156, 139, 51, 73),
    img: _r(0, 8.9, 39.2, 56.1),
    shadow: const FoodShadow(1, 64, 39),
    tag: const FoodTag(159.5, 211.5, 44, '2 days', Tone.soon),
    age: 2,
    stages: const ['Firm', 'Ripening', 'Perfect', 'Soft', 'Too far gone'],
    tips: const [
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
    box: _r(40.5, 254.5, 56, 60),
    img: _r(0, -12, 56, 60),
    shadow: const FoodShadow(6.5, 49, 43),
    tag: const FoodTag(46.5, 314.5, 44, '5 days', Tone.fine),
    age: 0,
    stages: const ['Firm', 'Ripe', 'Best now', 'Soft', 'Too far gone'],
    tips: const [
      'Slices cleanly.',
      'Good in a salad.',
      'Best day to eat it.',
      'Cook it down.',
      _compost,
    ],
  ),
  Food(
    id: 'strawberry',
    name: 'Strawberries',
    box: _r(162, 252, 41, 62),
    img: _r(0, -11.1, 41, 62),
    shadow: const FoodShadow(5, 51.5, 31),
    tag: const FoodTag(165.5, 314.5, 44, '4 days', Tone.fine),
    age: 0,
    stages: const ['Fresh', 'Ripe', 'Juiciest', 'Bruising', 'Too far gone'],
    tips: const [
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
    box: _r(23.5, 2.5, 72, 73),
    img: _r(0, 0, 72, 73),
    shadow: const FoodShadow(8.5, 68.5, 55),
    tag: const FoodTag(38.5, 83.5, 42, 'Today', Tone.today),
    age: 4,
    stages: const ['Crisp', 'Fresh', 'Eat today', 'Wilting', 'Too far gone'],
    tips: const [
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
    box: _r(33, 10, 54, 70),
    img: _r(0, 0, 54, 70),
    shadow: const FoodShadow(7, 66, 40),
    tag: const FoodTag(38, 83.5, 44, '6 days', Tone.fine),
    age: 0,
    stages: const ['Crisp', 'Sweet', 'Still good', 'Going soft', 'Too far gone'],
    tips: const [
      'Keeps well in the drawer.',
      'Great raw.',
      'Roast it.',
      'Cook it today.',
      _compost,
    ],
  ),
];

/// Foods that need eating soon (the "3 to eat soon" chip).
int get eatSoonCount => foods.where((f) => f.tag.tone != Tone.fine).length;

/// Rows on the "Eat this week" note on the door.
List<Food> get noteFoods {
  const order = ['lettuce', 'avocado', 'apple', 'strawberry'];
  return foods
      .where((f) => f.tag.tone != Tone.fine || f.id == 'strawberry')
      .toList()
    ..sort((a, b) => order.indexOf(a.id).compareTo(order.indexOf(b.id)));
}

/// Trimmed bounds of each stage image: aspect = width / height of the image,
/// box = the visible content as fractions [left, top, right, bottom].
class SpriteMeta {
  const SpriteMeta(this.aspect, this.box);
  final double aspect;
  final List<double> box;
}

const Map<String, SpriteMeta> spriteMeta = {
  'avocado': SpriteMeta(0.8632, [0.1189, 0.0316, 0.8841, 0.9816]),
  'bread': SpriteMeta(1.044, [0.1211, 0.0412, 0.8842, 0.9753]),
  'lemon': SpriteMeta(0.8789, [0.1228, 0.0421, 0.8832, 0.9763]),
  'lettuce': SpriteMeta(1.3058, [0.1316, 0.0619, 0.8684, 0.9725]),
  'strawberry': SpriteMeta(0.8105, [0.1234, 0.05, 0.8734, 0.9816]),
  'tomato': SpriteMeta(1.2141, [0.1237, 0.0511, 0.8763, 0.9744]),
  'pepper': SpriteMeta(0.8947, [0.1206, 0.0553, 0.8765, 0.9789]),
  'apple': SpriteMeta(1.0983, [0.1289, 0.0838, 0.8763, 0.974]),
};

// ---------------------------------------------------------------------------
// Ageing maths (ported 1:1 from the original page).
// ---------------------------------------------------------------------------

/// Continuous stage (0..4) after [days] more days.
double stageAt(Food f, double days) =>
    ((f.age + days) / 2).clamp(0.0, 4.0).toDouble();

/// Discrete stage used for the label, tip and dot.
int stageIndexAt(Food f, double days) =>
    math.min(4, ((f.age + days + 0.5) / 2).floor());

/// Days from today until the food is at its best (stage 2).
int bestDay(Food f) => math.max(0, 4 - f.age);

double _smoothstep(double t) => t * t * (3 - 2 * t);

/// Cross-fade weights between a stage and the next, given progress [t] (0..1).
(double, double) crossFade(double t) => (
      _smoothstep(((1 - t) * 2).clamp(0.0, 1.0).toDouble()),
      _smoothstep((2 * t).clamp(0.0, 1.0).toDouble()),
    );

class StageLayer {
  const StageLayer(this.asset, this.opacity);
  final String asset;
  final double opacity;
}

/// The one or two stage images (with opacities) that show a food at [days].
List<StageLayer> stageLayers(Food f, double days) {
  final a = stageAt(f, math.max(0, days));
  final i = a.floor();
  final s = math.min(4, i + 1);
  final (r, n) = crossFade(a - i);
  return [
    StageLayer(f.stageAsset(i), r),
    if (s != i && n > 0) StageLayer(f.stageAsset(s), n),
  ];
}

/// Where the stage art sits relative to the food's [Food.box], so the visible
/// (trimmed) content fills [Food.img] and rests on its bottom edge.
Rect shelfArtRect(Food f) {
  final e = spriteMeta[f.id]!;
  final a = e.box;
  final i = a[2] - a[0];
  final s = a[3] - a[1];
  final r = f.img;
  final n = math.min(r.width / i, (r.height * e.aspect) / s);
  final o = n / e.aspect;
  return Rect.fromLTWH(
    r.left + r.width / 2 - ((a[0] + a[2]) / 2) * n,
    r.top + r.height - a[3] * o,
    n,
    o,
  );
}

/// Fits an image of [aspect] (w / h) inside [r], centred (object-fit: contain).
Rect containRect(Rect r, double aspect) {
  final w = aspect >= 1 ? r.width : r.height * aspect;
  final h = aspect >= 1 ? r.width / aspect : r.height;
  return Rect.fromLTWH(
    r.left + (r.width - w) / 2,
    r.top + (r.height - h) / 2,
    w,
    h,
  );
}

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Weekday name [days] from today ("Friday", or "Fri" when [short]).
String weekdayIn(double days, {bool short = false}) {
  final d = DateTime.now().add(Duration(days: days.round()));
  final name = _weekdays[d.weekday - 1];
  return short ? name.substring(0, 3) : name;
}

/// Items standing in the three door bins.
class DoorItem {
  const DoorItem(this.id, this.x, this.w, this.h);
  final String id;
  final double x, w, h;
  String get asset => 'assets/img/$id.webp';
}

const List<List<DoorItem>> doorBins = [
  [DoorItem('door-butter', 34, 54, 34), DoorItem('door-yoghurt', 118, 41, 42)],
  [DoorItem('door-jam', 44, 34, 54), DoorItem('door-milk', 118, 35, 83)],
  [DoorItem('door-sauce', 50, 29, 83), DoorItem('door-milk', 121, 35, 83)],
];

/// Top of each bin on the door's back.
const List<double> doorBinTops = [60, 220, 386];

/// Every stage image, for precaching once the fridge lights up.
Iterable<String> get allStageAssets sync* {
  for (final f in foods) {
    for (var i = 0; i < 5; i++) {
      yield f.stageAsset(i);
    }
  }
}
