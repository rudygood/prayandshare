import 'package:flutter/material.dart';

class AppText {
  static const TextStyle title = TextStyle(fontSize: 22, fontWeight: FontWeight.w700);
  static const TextStyle appBarTitle = TextStyle(
    fontWeight: FontWeight.bold,
    color: Colors.white,
    fontSize: 18,
  );
  static const TextStyle heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  static const TextStyle body = TextStyle(fontSize: 14);
  // Email addresses overflow easily; every email field/display
  // uses this one size.
  static const TextStyle email = TextStyle(fontSize: 14);
  static const TextStyle small = TextStyle(fontSize: 12);
  static const TextStyle sectionLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w900,
    color: Color(0xFF616161),
    letterSpacing: 1.1,
  );
  static const TextStyle groupHeader = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w900,
    color: Color(0xFF616161),
    letterSpacing: 1.2,
  );
}
