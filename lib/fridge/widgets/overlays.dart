import 'package:flutter/material.dart';

import '../design.dart';
import '../model/catalog.dart';

/// "My fridge", with a count of what needs eating soon.
class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 0, 8, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.5),
        boxShadow: [
          BoxShadow(color: Palette.shadow(0.06), offset: const Offset(0, 4), blurRadius: 14),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('My fridge', style: inter(17, weight: FontWeight.w600)),
          Container(
            height: 29,
            padding: const EdgeInsets.symmetric(horizontal: 11.75),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.navy,
              borderRadius: BorderRadius.circular(14.5),
            ),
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

/// The hint at the bottom: navy while the door is shut, white once it's open.
class HintPill extends StatelessWidget {
  const HintPill({super.key, required this.doorOpen});

  final bool doorOpen;

  @override
  Widget build(BuildContext context) {
    const duration = Duration(milliseconds: 300);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.ease,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 17.5),
      decoration: BoxDecoration(
        color: doorOpen ? Colors.white : Palette.navy,
        borderRadius: BorderRadius.circular(19),
        boxShadow: [
          if (doorOpen)
            BoxShadow(color: Palette.shadow(0.10), offset: const Offset(0, 4), blurRadius: 14)
          else
            const BoxShadow(
              color: Color.fromRGBO(28, 41, 79, 0.28),
              offset: Offset(0, 8),
              blurRadius: 20,
            ),
        ],
      ),
      child: Align(
        widthFactor: 1,
        child: AnimatedDefaultTextStyle(
          duration: duration,
          style: inter(
            13,
            weight: doorOpen ? FontWeight.w500 : FontWeight.w600,
            color: doorOpen ? Palette.ink : Colors.white,
          ),
          child: Text(
            doorOpen ? 'Tap food, or a drawer to pull it out' : 'Drag the handle to open',
          ),
        ),
      ),
    );
  }
}

/// A short confirmation that drops in from the top bar.
class Toast extends StatelessWidget {
  const Toast(this.message, {super.key});

  final String message;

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
        decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(18)),
        child: Align(
          widthFactor: 1,
          child: Text(
            message,
            style: inter(13, weight: FontWeight.w600, color: Colors.white, letterSpacing: 0),
          ),
        ),
      ),
    );
  }
}
