import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/foods.dart';
import 'design.dart';
import 'scene/door.dart';
import 'scene/fridge_body.dart';
import 'sheet/food_flyer.dart';
import 'sheet/food_sheet.dart';

/// The whole app: a fridge you open by its handle, with food that ages on a
/// ruler.
///
/// Everything is laid out on the original page's 388 x 820 grid and scaled
/// uniformly to the phone; the canvas grows to fill whichever way the phone
/// is longer, with the 388 x 820 "device" centred in it.
class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _OpenFood {
  _OpenFood(this.food, this.from);
  final Food food;

  /// Where the food sat on its shelf, on the canvas.
  final Rect from;
  final ValueNotifier<double> days = ValueNotifier(0);
  bool closing = false;
}

class _DoorDrag {
  _DoorDrag(this.pointer, this.x0, this.a0, this.lastT) : lastX = x0;
  final int pointer;
  final double x0, a0;
  double lastX;
  Duration lastT;
  double v = 0;
  bool moved = false;
}

class _FridgeScreenState extends State<FridgeScreen> with TickerProviderStateMixin {
  static const _spring = SpringDescription(mass: 1, stiffness: 70, damping: 16);

  final _canvasKey = GlobalKey();
  final _artKeys = {for (final f in foods) f.id: GlobalKey()};

  // Door.
  late final AnimationController _door = AnimationController.unbounded(vsync: this)
    ..addListener(() => _angle.value = math.max(-2, _door.value));
  final _angle = ValueNotifier<double>(0);
  double _target = 0;
  _DoorDrag? _drag;
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  static final _wiggleX = TweenSequence<double>([
    for (final (a, b) in const [(0.0, 6.0), (6.0, -2.0), (-2.0, 3.0), (3.0, 0.0)])
      TweenSequenceItem(tween: Tween(begin: a, end: b).chain(CurveTween(curve: Curves.easeInOut)), weight: 25),
  ]);

  // Inside.
  DrawerSide? _openDrawer;
  bool _precached = false;

  // Sheet.
  _OpenFood? _open;
  bool _sheetUp = false;
  bool _landed = false;
  Flight? _flight;
  String? _toast;
  Timer? _toastTimer;

  // Canvas geometry, refreshed every layout.
  double _scale = 1;
  Offset _device = Offset.zero;
  Size _canvas = const Size(kDeviceW, kDeviceH);

  bool get _isOpen => _target == kOpenAngle;
  bool get _reduceMotion => MediaQuery.of(context).disableAnimations;

  @override
  void initState() {
    super.initState();
    _angle.addListener(_onAngle);
    _maybeWiggle();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final a in const ['face', 'interior', 'shelf-fronts', 'drawer-front', 'handle']) {
      precacheImage(AssetImage('assets/img/$a.webp'), context);
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _door.dispose();
    _press.dispose();
    _wiggle.dispose();
    _angle.dispose();
    super.dispose();
  }

  /// Nudge the handle once, the first time the app is opened.
  Future<void> _maybeWiggle() async {
    var seen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool('fridge-seen') ?? false;
      await prefs.setBool('fridge-seen', true);
    } catch (_) {}
    if (seen) return;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted || _reduceMotion || _angle.value != 0) return;
    _wiggle.forward(from: 0);
  }

  void _onAngle() {
    if (!_precached && _angle.value > 5) {
      _precached = true;
      for (final a in allStageAssets) {
        precacheImage(AssetImage(a), context);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Door
  // ---------------------------------------------------------------------------

  /// Swing the door to [target]: a spring carrying the release [velocity]
  /// after a drag, or an eased tween after a tap.
  void _go(double target, {double velocity = 0, bool spring = false}) {
    setState(() {
      _target = target;
      if (target == 0) _openDrawer = null;
    });
    _door.stop();
    _door.value = _angle.value;
    if (_reduceMotion) {
      _door.value = target;
      return;
    }
    final TickerFuture run;
    if (spring) {
      run = _door.animateWith(SpringSimulation(
        _spring,
        _angle.value,
        target,
        velocity,
        tolerance: const Tolerance(distance: 0.05, velocity: 2),
      ));
    } else {
      run = _door.animateTo(
        target,
        duration: Duration(milliseconds: target > _angle.value ? 950 : 750),
        curve: Ease.door,
      );
    }
    run.then((_) {
      _door.value = target;
      if (target == 0) HapticFeedback.lightImpact();
    });
  }

  void _toggleDoor() => _go(_isOpen ? 0 : kOpenAngle);

  void _onDoorDown(PointerDownEvent e) {
    if (_drag != null) return;
    if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) return;
    _door.stop();
    _press.forward();
    _drag = _DoorDrag(e.pointer, e.position.dx, _angle.value, e.timeStamp);
  }

  void _onDoorMove(PointerMoveEvent e) {
    final d = _drag;
    if (d == null || d.pointer != e.pointer) return;
    final s = (e.position.dx - d.x0) / _scale;
    if (s.abs() > 3) d.moved = true;
    var n = d.a0 + 0.44 * s;
    if (n < 0) {
      n *= 0.3;
    } else if (n > kOpenAngle) {
      n = kOpenAngle + (n - kOpenAngle) * 0.3;
    }
    final dtMs = (e.timeStamp - d.lastT).inMicroseconds / 1000;
    d.v = ((e.position.dx - d.lastX) / _scale * 0.44) / math.max(1, dtMs / 16.7);
    d.lastX = e.position.dx;
    d.lastT = e.timeStamp;
    _angle.value = n;
  }

  void _onDoorUp(PointerEvent e) {
    final d = _drag;
    if (d == null || d.pointer != e.pointer) return;
    _drag = null;
    _press.reverse();
    if (!d.moved) {
      _toggleDoor();
      return;
    }
    _go(
      _angle.value + 10 * d.v > kOpenAngle / 2 ? kOpenAngle : 0,
      velocity: 60 * d.v,
      spring: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Food sheet
  // ---------------------------------------------------------------------------

  /// Where the sprite rests in the sheet once it's up.
  Rect get _spriteRect => Rect.fromLTWH(
        _device.dx + kSpriteLeft,
        _canvas.height - kSheetH + kSpriteTopInSheet,
        kSpriteSize,
        kSpriteSize,
      );

  Rect _measureArt(Food f) {
    final art = _artKeys[f.id]!.currentContext!.findRenderObject()! as RenderBox;
    final canvas = _canvasKey.currentContext!.findRenderObject()!;
    return MatrixUtils.transformRect(art.getTransformTo(canvas), Offset.zero & art.size);
  }

  void _openFood(Food f) {
    if (_angle.value <= 103 || _open != null) return;
    final from = _measureArt(f);
    final fresh = stageLayers(f, 0);
    setState(() {
      _open = _OpenFood(f, from);
      _landed = false;
      _sheetUp = false;
      _flight = Flight(
        food: f,
        from: from,
        to: containRect(_spriteRect, spriteMeta[f.id]!.aspect),
        start: fresh,
        end: fresh,
        back: false,
      );
    });
    // Let the sheet mount below the screen first so it slides up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open?.food == f) setState(() => _sheetUp = true);
    });
  }

  void _closeSheet() {
    final o = _open;
    if (o == null || o.closing) return;
    o.closing = true;
    _toastTimer?.cancel();
    setState(() {
      _toast = null;
      _landed = false;
      _sheetUp = false;
      _flight = Flight(
        food: o.food,
        from: containRect(_spriteRect, spriteMeta[o.food.id]!.aspect),
        to: o.from,
        start: stageLayers(o.food, o.days.value),
        end: stageLayers(o.food, 0),
        back: true,
      );
    });
  }

  void _onFlightEnd() {
    final f = _flight;
    if (f == null) return;
    setState(() {
      _flight = null;
      if (f.back) {
        _open = null;
      } else {
        _landed = true;
      }
    });
  }

  void _onCta() {
    final o = _open;
    if (o == null || o.closing || _toastTimer?.isActive == true) return;
    final f = o.food;
    final best = bestDay(f);
    final eatNow = stageIndexAt(f, math.max(0, o.days.value)) >= 4 || best == 0;
    setState(() {
      _toast = eatNow ? 'Okay, eat it today' : 'Reminder set for ${weekdayIn(best.toDouble())}';
    });
    _toastTimer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _toast = null);
      _closeSheet();
    });
  }

  // ---------------------------------------------------------------------------
  // Layout
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        type: MaterialType.transparency,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [C.bgTop, C.bgBottom],
            ),
          ),
          child: LayoutBuilder(builder: (context, box) {
            final s = math.min(box.maxWidth / kDeviceW, box.maxHeight / kDeviceH);
            _scale = s;
            _canvas = Size(box.maxWidth / s, box.maxHeight / s);
            _device = Offset((_canvas.width - kDeviceW) / 2, (_canvas.height - kDeviceH) / 2);
            return FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                key: _canvasKey,
                width: _canvas.width,
                height: _canvas.height,
                child: Stack(clipBehavior: Clip.none, children: _layers()),
              ),
            );
          }),
        ),
      ),
    );
  }

  List<Widget> _layers() {
    final dev = _device;
    final o = _open;
    return [
      Positioned(left: dev.dx + 16, top: dev.dy + 74, width: 356, height: 45, child: const _TopBar()),
      Positioned(
        left: 0,
        right: 0,
        top: dev.dy + 736,
        child: Center(child: _Hint(open: _isOpen)),
      ),
      Positioned.fill(
        child: AnimatedBuilder(
          animation: Listenable.merge([_angle, _press, _wiggle]),
          builder: (context, _) => _scene(),
        ),
      ),
      if (o != null || _flight != null)
        Positioned.fill(
          child: IgnorePointer(
            ignoring: !_sheetUp,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeSheet,
              child: AnimatedOpacity(
                opacity: _sheetUp ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.ease,
                child: ColoredBox(color: C.shadow(0.28)),
              ),
            ),
          ),
        ),
      if (o != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: kSheetH,
          child: AnimatedSlide(
            offset: _sheetUp ? Offset.zero : const Offset(0, 1.05),
            duration: const Duration(milliseconds: 450),
            curve: Ease.out,
            child: FoodSheet(
              key: ObjectKey(o),
              food: o.food,
              landed: _landed,
              days: o.days,
              scale: _scale,
              onClose: _closeSheet,
              onCta: _onCta,
            ),
          ),
        ),
      if (_toast != null)
        Positioned(
          left: 0,
          right: 0,
          top: dev.dy + 110,
          child: Center(child: _Toast(_toast!, key: ValueKey(_toast))),
        ),
      if (_flight != null) FoodFlyer(key: ObjectKey(_flight), flight: _flight!, onEnd: _onFlightEnd),
    ];
  }

  Widget _scene() {
    final a = _angle.value;
    final v = (a / kOpenAngle).clamp(0.0, 1.0);
    final origin = Offset(_device.dx + 59 - 41 * v, _device.dy + kFridgeTop);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: origin.dx,
          top: origin.dy,
          width: kFridgeW,
          height: kFridgeH,
          child: FridgeBody(
            angle: a,
            openDrawer: _openDrawer,
            hiddenFoodId: _open?.food.id,
            artKeys: _artKeys,
            onFoodTap: _openFood,
            onDrawer: (s) => setState(() => _openDrawer = s),
          ),
        ),
        Positioned.fill(
          child: FridgeDoor(
            fridgeOrigin: origin,
            angle: a,
            pressed: Curves.easeOut.transform(_press.value),
            wiggleX: _wiggle.isAnimating ? _wiggleX.evaluate(_wiggle) : 0,
            isOpen: _isOpen,
            onToggle: _toggleDoor,
            drag: DoorDragHandlers(onDown: _onDoorDown, onMove: _onDoorMove, onUp: _onDoorUp),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.5),
        boxShadow: [BoxShadow(color: C.shadow(0.06), offset: const Offset(0, 4), blurRadius: 14)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('My fridge', style: inter(17, weight: FontWeight.w600)),
          Container(
            height: 29,
            padding: const EdgeInsets.symmetric(horizontal: 11.75),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.navy, borderRadius: BorderRadius.circular(14.5)),
            child: Text(
              '$eatSoonCount to eat soon',
              style: inter(12, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// The pill at the bottom: navy while closed, white once open.
class _Hint extends StatelessWidget {
  const _Hint({required this.open});
  final bool open;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.ease,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 17.5),
      decoration: BoxDecoration(
        color: open ? Colors.white : C.navy,
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          open
              ? BoxShadow(color: C.shadow(0.10), offset: const Offset(0, 4), blurRadius: 14)
              : const BoxShadow(color: Color.fromRGBO(28, 41, 79, 0.28), offset: Offset(0, 8), blurRadius: 20),
        ],
      ),
      child: Align(
        widthFactor: 1,
        child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 300),
          style: inter(
            13,
            weight: open ? FontWeight.w500 : FontWeight.w600,
            color: open ? C.ink : Colors.white,
          ),
          child: Text(open ? 'Tap food, or a drawer to pull it out' : 'Drag the handle to open'),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      curve: Ease.out,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, -8 * (1 - t)), child: child),
      ),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(18)),
        child: Align(
          widthFactor: 1,
          child: Text(text, style: inter(13, weight: FontWeight.w600, color: Colors.white, letterSpacing: 0)),
        ),
      ),
    );
  }
}
