import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../design.dart';
import '../model/catalog.dart';
import '../model/food.dart';
import '../widgets/primitives.dart';
import 'door_controller.dart';

/// The fridge door, drawn as a set of flat planes in 3D.
///
/// A [Transform] flattens its child into its own plane, so nested transforms
/// don't build a 3D scene. Instead each plane (front, edge, inner liner, every
/// bin wall and item) gets its full matrix, from the fridge's perspective down,
/// and the door shows its front or its inside depending on which way the
/// front's projected outline winds.
///
/// The widget fills the whole canvas so the open door, which swings out past
/// the fridge, can still be dragged. [fridgeOrigin] places the fridge on the
/// canvas; [scale] converts pointer positions to design units.
class FridgeDoor extends StatelessWidget {
  const FridgeDoor({
    super.key,
    required this.door,
    required this.fridgeOrigin,
    required this.scale,
  });

  final DoorController door;
  final Offset fridgeOrigin;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final base = _multiply([
      Matrix4.translationValues(fridgeOrigin.dx, fridgeOrigin.dy, 0),
      _perspective(),
      _element(0, 0, kFridgeW, kFridgeH / 2, Matrix4.rotationY(_radians(door.angle))),
    ]);

    final edge = _plane(
      _multiply([base, _element(0, 8, 0, 265, Matrix4.rotationY(_radians(90)))]),
      const Size(kDoorThickness, 530),
      _draggable(const _Edge()),
    );

    if (_facesViewer(base, const Size(kFridgeW, kFridgeH))) {
      final press = door.handlePress;
      final handle = _multiply([
        base,
        _element(
          11 + door.handleWiggle,
          173,
          54.5,
          15,
          _multiply([
            Matrix4.translationValues(0, 0, 14 * press),
            Matrix4.rotationY(_radians(-10 * press)),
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
              label: door.isOpen ? 'Close fridge' : 'Open fridge',
              // Keep the note's text out of the button's label.
              explicitChildNodes: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: door.toggle,
                child: const _DoorFront(),
              ),
            ),
          ),
          _plane(
            handle,
            const Size(109, 30),
            _draggable(const LayerImage('assets/img/handle.webp')),
          ),
        ],
      );
    }

    // The inside of the door: one door-thickness behind the front, turned to
    // face into the fridge.
    final inside = _multiply([
      base,
      _element(
        0,
        0,
        kFridgeW / 2,
        kFridgeH / 2,
        _multiply([
          Matrix4.translationValues(0, 0, -kDoorThickness),
          Matrix4.rotationY(_radians(180)),
        ]),
      ),
    ]);

    final planes = <Widget>[
      edge,
      _plane(
        inside,
        const Size(kFridgeW, kFridgeH),
        Semantics(
          button: true,
          label: 'Close fridge',
          onTap: door.toggle,
          child: _draggable(const _Liner()),
        ),
      ),
    ];

    for (final bin in doorBins) {
      final binMatrix = _multiply([inside, Matrix4.translationValues(26, bin.top, 0)]);
      Widget binPlane(Matrix4 m, Size size, Widget child) =>
          _plane(_multiply([binMatrix, m]), size, IgnorePointer(child: child));

      planes
        ..add(
          binPlane(
            _element(0, 90, 110, 0, Matrix4.rotationX(_radians(90))),
            const Size(220, 46),
            const _BinFloor(),
          ),
        )
        ..add(
          binPlane(
            _element(0, 58, 0, 16, Matrix4.rotationY(_radians(-90))),
            const Size(46, 32),
            const _BinSide(),
          ),
        )
        ..add(
          binPlane(
            _element(220, 58, 0, 16, Matrix4.rotationY(_radians(-90))),
            const Size(46, 32),
            const _BinSide(),
          ),
        );

      for (final item in bin.items) {
        // Items stand mid-bin and turn against the door, so like cardboard
        // cut-outs they always face you.
        final m = _element(
          item.x,
          90 - item.height,
          item.width / 2,
          item.height,
          _multiply([
            Matrix4.translationValues(0, 0, 23),
            Matrix4.rotationY(_radians(-(door.angle + 180))),
          ]),
        );
        planes.add(
          binPlane(
            m,
            Size(item.width, item.height),
            Image.asset(
              item.asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        );
      }
      planes.add(
        binPlane(Matrix4.translationValues(0, 64, 46), const Size(220, 26), const _BinLip()),
      );
    }

    return Stack(clipBehavior: Clip.none, children: planes);
  }

  /// Lets [child] drag the door. Taps (no movement) toggle it.
  Widget _draggable(Widget child) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) {
      if (e.kind == PointerDeviceKind.mouse && e.buttons != kPrimaryMouseButton) return;
      door.dragStart(e.pointer, e.position.dx / scale, e.timeStamp);
    },
    onPointerMove: (e) => door.dragUpdate(e.pointer, e.position.dx / scale, e.timeStamp),
    onPointerUp: (e) => door.dragEnd(e.pointer),
    onPointerCancel: (e) => door.dragEnd(e.pointer),
    child: child,
  );
}

// ---------------------------------------------------------------------------
// 3D helpers
// ---------------------------------------------------------------------------

double _radians(double degrees) => degrees * math.pi / 180;

/// The product of [matrices], outermost first.
Matrix4 _multiply(List<Matrix4> matrices) =>
    matrices.skip(1).fold(matrices.first.clone(), (product, m) => product..multiply(m));

/// The fridge's perspective, viewed from 24% of the way across and halfway
/// down, so the hinge side recedes less than the handle side.
Matrix4 _perspective() {
  const ox = kFridgeW * 0.24;
  const oy = kFridgeH / 2;
  final p = Matrix4.identity()..setEntry(3, 2, -1 / kPerspective);
  return _multiply([
    Matrix4.translationValues(ox, oy, 0),
    p,
    Matrix4.translationValues(-ox, -oy, 0),
  ]);
}

/// A plane at ([left], [top]) in its parent, transformed by [transform] about
/// the point ([originX], [originY]) in its own box.
Matrix4 _element(double left, double top, double originX, double originY, Matrix4 transform) =>
    _multiply([
      Matrix4.translationValues(left + originX, top + originY, 0),
      transform,
      Matrix4.translationValues(-originX, -originY, 0),
    ]);

/// Whether a plane drawn with [matrix] shows its front: its corners, projected
/// onto the screen, still go round clockwise (a positive shoelace area).
bool _facesViewer(Matrix4 matrix, Size size) {
  final corners = [
    for (final corner in [
      Offset.zero,
      size.topRight(Offset.zero),
      size.bottomRight(Offset.zero),
      size.bottomLeft(Offset.zero),
    ])
      MatrixUtils.transformPoint(matrix, corner),
  ];
  var area = 0.0;
  for (var i = 0; i < corners.length; i++) {
    final a = corners[i];
    final b = corners[(i + 1) % corners.length];
    area += a.dx * b.dy - b.dx * a.dy;
  }
  return area > 0;
}

/// [child] at [size], drawn through [matrix] from the canvas origin.
Widget _plane(Matrix4 matrix, Size size, Widget child) => Positioned(
  left: 0,
  top: 0,
  width: size.width,
  height: size.height,
  child: Transform(transform: matrix, child: child),
);

// ---------------------------------------------------------------------------
// Faces
// ---------------------------------------------------------------------------

/// Turns the door photo grey, a little brighter and a little softer.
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
    Widget magnet(String name, Rect rect, double degrees) => Positioned.fromRect(
      rect: rect,
      child: Transform.rotate(
        angle: _radians(degrees),
        child: ShadowedImage('assets/img/$name.webp'),
      ),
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
        magnet('strawberry', const Rect.fromLTWH(30, 40, 34, 51), 8),
        magnet('lemon', const Rect.fromLTWH(200, 60, 40, 56), -12),
        magnet('avocado', const Rect.fromLTWH(44, 330, 30, 42), -10),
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
      angle: _radians(-4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(11, 13, 11, 0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(3),
          boxShadow: [
            BoxShadow(color: Palette.shadow(0.14), offset: const Offset(0, 5), blurRadius: 12),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Eat this week',
                  style: inter(12.5, weight: FontWeight.w600, color: Palette.navy),
                ),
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
                          f.tag.text.toLowerCase(),
                          style: inter(
                            10,
                            weight: FontWeight.w600,
                            color: f.tag.urgency == Urgency.fine
                                ? Palette.grey
                                : Palette.urgency(f.tag.urgency),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            // The pin, centred over the top edge.
            Positioned(
              left: 41,
              top: -20,
              child: Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: Palette.navy,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.25),
                      offset: Offset(0, 2),
                      blurRadius: 3,
                    ),
                  ],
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
