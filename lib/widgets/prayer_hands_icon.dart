import 'package:flutter/material.dart';

class PrayerHandsIcon extends StatelessWidget {
  const PrayerHandsIcon({super.key, this.size = 26, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? IconTheme.of(context).color;
    final handSize = size * 0.62;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: size * 0.08,
            child: Transform.scale(
              scaleX: -1,
              child: Icon(Icons.front_hand, size: handSize, color: iconColor),
            ),
          ),
          Positioned(
            right: size * 0.08,
            child: Icon(Icons.front_hand, size: handSize, color: iconColor),
          ),
        ],
      ),
    );
  }
}
