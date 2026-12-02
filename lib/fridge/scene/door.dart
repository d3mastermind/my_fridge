import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/foods.dart';
import '../design.dart';
import '../widgets/basics.dart';

/// Pointer handlers that drag the door (shared by the handle, edge and back).
class DoorDragHandlers {
  const DoorDragHandlers({
    required this.onDown,
    required this.onMove,
    required this.onUp,
  });
  final PointerDownEventListener onDown;
  final PointerMoveEventListener onMove;
  final void Function(PointerEvent) onUp;

  Widget wrap(Widget child) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: onDown,
        onPointerMove: onMove,
        onPointerUp: onUp,
        onPointerCancel: onUp,
        child: child,
      );
}

/// The fridge door, drawn as a set of flat planes in 3D.
///
/// Flutter has no `transform-style: preserve-3d` or `backface-visibility`, so
/// each plane (front, edge, back liner, every bin wall and item) gets its full
/// matrix from the fridge's perspective down, and we pick front or back by
/// whether the front's projected outline is wound clockwise.
///
/// The widget fills the whole canvas so the open door stays hit-testable
/// outside the fridge's box; [fridgeOrigin] places the fridge on the canvas.
class FridgeDoor extends StatelessWidget {
  const FridgeDoor({
    super.key,
    required this.fridgeOrigin,
    required this.angle,
    required this.pressed,
    required this.wiggleX,
    required this.isOpen,
    required this.onToggle,
    required this.drag,
  });

  final Offset fridgeOrigin;
  final double angle;

  /// 0..1: handle lifted toward the finger.
  final double pressed;

  /// First-launch nudge on the handle, in design units.
  final double wiggleX;
  final bool isOpen;
  final VoidCallback onToggle;
  final DoorDragHandlers drag;

  @override
  Widget build(BuildContext context) {
    final base = _mul([
      Matrix4.translationValues(fridgeOrigin.dx, fridgeOrigin.dy, 0),
      _perspective(),
      _el(0, 0, kFridgeW, kFridgeH / 2, Matrix4.rotationY(_rad(angle))),
    ]);

    final edge = _plane(
      _mul([base, _el(0, 8, 0, 265, Matrix4.rotationY(_rad(90)))]),
      const Size(kDoorThickness, 530),
      drag.wrap(const _Edge()),
    );

    if (_facesViewer(base, const Size(kFridgeW, kFridgeH))) {
      final handle = _mul([
        base,
        _el(
          11 + wiggleX,
          173,
          54.5,
          15,
          _mul([
            Matrix4.translationValues(0, 0, 14 * pressed),
            Matrix4.rotationY(_rad(-10 * pressed)),
          ]),
        ),
      ]);
      return Stack(
        clipBehavior: Clip.none,
        children: [
          edge,
          _plane(
            base,
            const Size(kFridgeW, kFridgeH),
            Semantics(
              button: true,
              label: isOpen ? 'Close fridge' : 'Open fridge',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onToggle,
                child: const _DoorFront(),
              ),
            ),
          ),
          _plane(
            handle,
            const Size(109, 30),
            drag.wrap(const LayerImage('assets/img/handle.webp')),
          ),
        ],
      );
    }

    // Inside of the door: 16 behind the front, turned to face the fridge.
    final back = _mul([
      base,
      _el(0, 0, kFridgeW / 2, kFridgeH / 2, _mul([
        Matrix4.translationValues(0, 0, -kDoorThickness),
        Matrix4.rotationY(_rad(180)),
      ])),
    ]);

    final planes = <Widget>[
      edge,
      _plane(back, const Size(kFridgeW, kFridgeH), drag.wrap(const _Liner())),
    ];

    for (var b = 0; b < doorBins.length; b++) {
      final bin = _mul([back, Matrix4.translationValues(26, doorBinTops[b], 0)]);
      Widget p(Matrix4 m, Size s, Widget child) =>
          _plane(_mul([bin, m]), s, IgnorePointer(child: child));

      planes
        ..add(p(_el(0, 90, 110, 0, Matrix4.rotationX(_rad(90))), const Size(220, 46), const _BinFloor()))
        ..add(p(_el(0, 58, 0, 16, Matrix4.rotationY(_rad(-90))), const Size(46, 32), const _BinSide()))
        ..add(p(_el(220, 58, 0, 16, Matrix4.rotationY(_rad(-90))), const Size(46, 32), const _BinSide()));

      for (final item in doorBins[b]) {
        // Items stand mid-bin and turn against the door so they always face
        // you, like cut-outs.
        final m = _el(
          item.x,
          90 - item.h,
          item.w / 2,
          item.h,
          _mul([
            Matrix4.translationValues(0, 0, 23),
            Matrix4.rotationY(_rad(-(angle + 180))),
          ]),
        );
        planes.add(p(
          m,
          Size(item.w, item.h),
          Image.asset(item.asset, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
        ));
      }
      planes.add(p(Matrix4.translationValues(0, 64, 46), const Size(220, 26), const _BinLip()));
    }

    return Stack(clipBehavior: Clip.none, children: planes);
  }
}

// ---------------------------------------------------------------------------
// 3D helpers
// ---------------------------------------------------------------------------

double _rad(double deg) => deg * math.pi / 180;

Matrix4 _mul(List<Matrix4> ms) =>
    ms.skip(1).fold(ms.first.clone(), (acc, m) => acc..multiply(m));

/// CSS `perspective: 100rem; perspective-origin: 24% 50%` on the fridge.
Matrix4 _perspective() {
  const ox = kFridgeW * 0.24;
  const oy = kFridgeH / 2;
  final p = Matrix4.identity()..setEntry(3, 2, -1 / kPerspective);
  return _mul([
    Matrix4.translationValues(ox, oy, 0),
    p,
    Matrix4.translationValues(-ox, -oy, 0),
  ]);
}

/// An element at ([left], [top]) in its parent, transformed by [t] about its
/// transform-origin ([ox], [oy]).
Matrix4 _el(double left, double top, double ox, double oy, Matrix4 t) => _mul([
      Matrix4.translationValues(left + ox, top + oy, 0),
      t,
      Matrix4.translationValues(-ox, -oy, 0),
    ]);

/// Whether a plane drawn with [m] shows its front (its projected corners keep
/// their clockwise order on screen).
bool _facesViewer(Matrix4 m, Size size) {
  final s = m.storage;
  Offset proj(double x, double y) {
    final w = s[3] * x + s[7] * y + s[15];
    return Offset(
      (s[0] * x + s[4] * y + s[12]) / w,
      (s[1] * x + s[5] * y + s[13]) / w,
    );
  }

  final pts = [
    proj(0, 0),
    proj(size.width, 0),
    proj(size.width, size.height),
    proj(0, size.height),
  ];
  var area = 0.0;
  for (var i = 0; i < 4; i++) {
    final a = pts[i], b = pts[(i + 1) % 4];
    area += a.dx * b.dy - b.dx * a.dy;
  }
  return area > 0;
}

Widget _plane(Matrix4 m, Size size, Widget child) => Positioned(
      left: 0,
      top: 0,
      width: size.width,
      height: size.height,
      child: Transform(transform: m, child: child),
    );

// ---------------------------------------------------------------------------
// Faces
// ---------------------------------------------------------------------------

/// CSS `saturate(0) brightness(1.045) contrast(.97)` on the door photo.
const _doorFilter = ColorFilter.matrix([
  0.2159, 0.7248, 0.0730, 0, 3.825, //
  0.2159, 0.7248, 0.0730, 0, 3.825, //
  0.2159, 0.7248, 0.0730, 0, 3.825, //
  0, 0, 0, 1, 0,
]);

class _DoorFront extends StatelessWidget {
  const _DoorFront();

  @override
  Widget build(BuildContext context) {
    Widget magnet(String asset, double l, double t, double w, double h, double deg) =>
        Positioned(
          left: l,
          top: t,
          width: w,
          height: h,
          child: Transform.rotate(angle: _rad(deg), child: ShadowedImage(asset)),
        );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: const ColorFiltered(
              colorFilter: _doorFilter,
              child: LayerImage('assets/img/face.webp', fit: BoxFit.cover),
            ),
          ),
        ),
        magnet('assets/img/strawberry.webp', 30, 40, 34, 51, 8),
        magnet('assets/img/lemon.webp', 200, 60, 40, 56, -12),
        magnet('assets/img/avocado.webp', 44, 330, 30, 42, -10),
        const Positioned(left: 132, top: 262, width: 118, height: 108, child: _Note()),
      ],
    );
  }
}

/// The "Eat this week" note pinned to the door.
class _Note extends StatelessWidget {
  const _Note();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: _rad(-4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 13, 11, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(3),
          boxShadow: [BoxShadow(color: C.shadow(0.14), offset: const Offset(0, 5), blurRadius: 12)],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Eat this week', style: inter(12.5, weight: FontWeight.w600, color: C.navy)),
                const SizedBox(height: 6),
                for (final f in noteFoods)
                  SizedBox(
                    height: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(f.name, style: inter(10)),
                        Text(
                          f.tag.text == 'Today' ? 'today' : f.tag.text,
                          style: inter(
                            10,
                            weight: FontWeight.w600,
                            color: f.tag.tone == Tone.fine ? C.grey : C.tone(f.tag.tone),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            Positioned(
              left: 52 - 11,
              top: -7 - 13,
              child: Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: C.navy,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.25), offset: Offset(0, 2), blurRadius: 3)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The door's thickness, seen as it swings.
class _Edge extends StatelessWidget {
  const _Edge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: const LinearGradient(colors: [Color(0xFFD5D9E0), Color(0xFFE9EBEF)]),
        ),
      );
}

/// Inner skin of the door, with its moulded rim.
class _Liner extends StatelessWidget {
  const _Liner();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFFF1F2F5),
      ),
      padding: const EdgeInsets.all(10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color.fromRGBO(15, 23, 42, 0.05)),
          gradient: const LinearGradient(
            colors: [Color(0xFFE9EBEF), Color(0xFFFCFCFD), Color(0xFFFCFCFD), Color(0xFFE5E8EC)],
            stops: [0, 0.3, 0.7, 1],
          ),
        ),
      ),
    );
  }
}

class _BinFloor extends StatelessWidget {
  const _BinFloor();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.fromRGBO(200, 210, 222, 0.55), Color.fromRGBO(225, 232, 240, 0.75)],
          ),
        ),
      );
}

class _BinSide extends StatelessWidget {
  const _BinSide();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color.fromRGBO(214, 224, 236, 0.5),
          border: Border.all(color: const Color.fromRGBO(255, 255, 255, 0.6)),
        ),
      );
}

/// The clear front lip of a door bin.
class _BinLip extends StatelessWidget {
  const _BinLip();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: const Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color.fromRGBO(255, 255, 255, 0.55), Color.fromRGBO(214, 226, 240, 0.35)],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 1,
            child: ColoredBox(color: Color.fromRGBO(255, 255, 255, 0.9)),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1,
            child: ColoredBox(color: Color.fromRGBO(150, 165, 185, 0.4)),
          ),
        ],
      ),
    );
  }
}
