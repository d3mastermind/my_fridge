import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'model/ageing.dart';
import 'model/catalog.dart';
import 'model/food.dart';
import 'scene/door.dart';
import 'scene/door_controller.dart';
import 'scene/fridge_body.dart';
import 'sheet/food_flyer.dart';
import 'sheet/food_sheet.dart';
import 'widgets/overlays.dart';

/// The whole app: a fridge you open by its handle, full of food you can tap to
/// see how it will age.
///
/// Everything is laid out on a fixed design grid and scaled to the phone (see
/// [DesignCanvas]). This screen owns what spans the scene: the door,
/// which drawer is out, and a food's trip from its shelf into the sheet and
/// back.
class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

/// The food whose sheet is showing.
class _OpenFood {
  _OpenFood(this.food, this.shelfRect);

  final Food food;

  /// Where the food's art sits in the fridge, on the canvas.
  final Rect shelfRect;

  /// Days ahead, as picked on the sheet's ruler.
  final daysAhead = ValueNotifier<double>(0);

  bool closing = false;
}

class _FridgeScreenState extends State<FridgeScreen> with TickerProviderStateMixin {
  static const _seenKey = 'fridge-seen';

  late final _door = DoorController(vsync: this)..addListener(_onDoorChanged);
  final _canvasKey = GlobalKey();
  final _artKeys = {for (final food in foods) food.id: GlobalKey()};

  DrawerSide? _openDrawer;
  bool _stagesPrecached = false;

  _OpenFood? _open;
  bool _sheetUp = false;
  bool _landed = false;
  Flight? _flight;
  String? _toast;
  Timer? _toastTimer;

  DesignCanvas get _canvas => DesignCanvas.fit(MediaQuery.sizeOf(context));

  @override
  void initState() {
    super.initState();
    _wiggleOnFirstLaunch();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _door.reduceMotion = MediaQuery.disableAnimationsOf(context);
    for (final name in const ['face', 'handle', 'interior', 'shelf-fronts', 'drawer-front']) {
      precacheImage(AssetImage('assets/img/$name.webp'), context);
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _door.dispose();
    _open?.daysAhead.dispose();
    super.dispose();
  }

  /// Nudges the handle, a moment after the app first opens.
  Future<void> _wiggleOnFirstLaunch() async {
    var seen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(_seenKey) ?? false;
      await prefs.setBool(_seenKey, true);
    } on Exception {
      // Without storage, the hint shows on every launch rather than never.
    }
    if (seen) return;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) _door.wiggle();
  }

  void _onDoorChanged() {
    // Decode every stage picture while the door swings, before any is needed.
    if (!_stagesPrecached && _door.isLit) {
      _stagesPrecached = true;
      for (final asset in allStageAssets) {
        precacheImage(AssetImage(asset), context);
      }
    }
    if (!_door.isOpen && _openDrawer != null) setState(() => _openDrawer = null);
  }

  // ---------------------------------------------------------------------------
  // Food sheet
  // ---------------------------------------------------------------------------

  /// Where the sheet's picture of [food] sits, on the canvas.
  Rect _sheetSpriteRect(Food food) {
    final canvas = _canvas;
    final sheetOrigin = Offset(canvas.device.dx, canvas.size.height - FoodSheet.height);
    return food.sprite.containIn(FoodSheet.spriteRect.shift(sheetOrigin));
  }

  /// Where [food]'s art currently sits on the canvas, through every transform
  /// between them (a pulled-out drawer is scaled up, for one).
  Rect _shelfRect(Food food) {
    final art = _artKeys[food.id]!.currentContext!.findRenderObject()! as RenderBox;
    final canvas = _canvasKey.currentContext!.findRenderObject()!;
    return MatrixUtils.transformRect(art.getTransformTo(canvas), Offset.zero & art.size);
  }

  void _openFood(Food food) {
    if (!_door.insideReachable || _open != null) return;
    final shelfRect = _shelfRect(food);
    final fresh = stageLayers(food, 0);
    setState(() {
      _open = _OpenFood(food, shelfRect);
      _landed = false;
      _sheetUp = false;
      _flight = Flight(
        from: shelfRect,
        to: _sheetSpriteRect(food),
        fromLayers: fresh,
        toLayers: fresh,
        returning: false,
      );
    });
    // Mount the sheet below the screen first, so that it slides up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open?.food == food) setState(() => _sheetUp = true);
    });
  }

  void _closeSheet() {
    final open = _open;
    if (open == null || open.closing) return;
    open.closing = true;
    _toastTimer?.cancel();
    setState(() {
      _toast = null;
      _landed = false;
      _sheetUp = false;
      _flight = Flight(
        from: _sheetSpriteRect(open.food),
        to: open.shelfRect,
        fromLayers: stageLayers(open.food, open.daysAhead.value),
        toLayers: stageLayers(open.food, 0),
        returning: true,
      );
    });
  }

  void _onLanded() {
    final flight = _flight;
    if (flight == null) return;
    final open = _open;
    setState(() {
      _flight = null;
      if (flight.returning) {
        _open = null;
      } else {
        _landed = true;
      }
    });
    if (flight.returning && open != null) {
      // After the sheet listening to it has gone.
      WidgetsBinding.instance.addPostFrameCallback((_) => open.daysAhead.dispose());
    }
  }

  /// Confirms with a toast (there are no real reminders), then closes.
  void _onCta() {
    final open = _open;
    if (open == null || open.closing || (_toastTimer?.isActive ?? false)) return;
    final food = open.food;
    setState(() {
      _toast = eatToday(food, open.daysAhead.value)
          ? 'Okay, eat it today'
          : 'Reminder set for ${weekdayIn(bestDay(food).toDouble())}';
    });
    _toastTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) _closeSheet();
    });
  }

  // ---------------------------------------------------------------------------
  // Layout
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final canvas = _canvas;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        type: MaterialType.transparency,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.backgroundTop, Palette.backgroundBottom],
            ),
          ),
          // Lay everything out in design units, then scale it to the screen.
          child: FittedBox(
            fit: BoxFit.fill,
            child: SizedBox.fromSize(
              key: _canvasKey,
              size: canvas.size,
              child: Stack(clipBehavior: Clip.none, children: _layers(canvas)),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _layers(DesignCanvas canvas) {
    final device = canvas.device;
    final open = _open;
    final flight = _flight;
    final toast = _toast;
    return [
      Positioned(
        left: device.dx + 16,
        top: device.dy + 74,
        width: 356,
        height: 45,
        child: const TopBar(),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: device.dy + 736,
        child: Center(
          child: ListenableBuilder(
            listenable: _door,
            builder: (context, _) => HintPill(doorOpen: _door.isOpen),
          ),
        ),
      ),
      Positioned.fill(
        child: ListenableBuilder(listenable: _door, builder: (context, _) => _fridge(canvas)),
      ),
      if (open != null || flight != null) Positioned.fill(child: _scrim()),
      if (open != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: FoodSheet.height,
          child: AnimatedSlide(
            offset: _sheetUp ? Offset.zero : const Offset(0, 1.05),
            duration: const Duration(milliseconds: 450),
            curve: Ease.out,
            child: FoodSheet(
              key: ObjectKey(open),
              food: open.food,
              landed: _landed,
              days: open.daysAhead,
              onClose: _closeSheet,
              onCta: _onCta,
            ),
          ),
        ),
      if (toast != null)
        Positioned(
          left: 0,
          right: 0,
          top: device.dy + 110,
          child: Center(child: Toast(toast, key: ValueKey(toast))),
        ),
      if (flight != null) FoodFlyer(key: ObjectKey(flight), flight: flight, onLanded: _onLanded),
    ];
  }

  Widget _fridge(DesignCanvas canvas) {
    // The fridge slides left as the door opens, making room for the door.
    final left = kFridgeLeftClosed + (kFridgeLeftOpen - kFridgeLeftClosed) * _door.openness;
    final origin = canvas.device + Offset(left, kFridgeTop);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: origin.dx,
          top: origin.dy,
          width: kFridgeW,
          height: kFridgeH,
          child: FridgeBody(
            lit: _door.isLit,
            reachable: _door.insideReachable,
            openness: _door.openness,
            openDrawer: _openDrawer,
            hiddenFoodId: _open?.food.id,
            artKeys: _artKeys,
            onFoodTap: _openFood,
            onDrawer: (side) => setState(() => _openDrawer = side),
          ),
        ),
        Positioned.fill(
          child: FridgeDoor(door: _door, fridgeOrigin: origin, scale: canvas.scale),
        ),
      ],
    );
  }

  /// Dims the fridge behind the sheet; tapping it closes the sheet.
  ///
  /// It takes every touch for as long as a food is out of the fridge, even
  /// before it has faded in, so the door can't be swung shut behind a food in
  /// flight.
  Widget _scrim() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _closeSheet,
      child: AnimatedOpacity(
        opacity: _sheetUp ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.ease,
        child: ColoredBox(color: Palette.shadow(0.28)),
      ),
    );
  }
}
