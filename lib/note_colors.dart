import 'package:flutter/material.dart';

/// Palette a note can be tagged with. Index 0 is the default (no tint).
const List<Color> noteColors = [
  Colors.white,
  Color(0xFFFFCDD2),
  Color(0xFFFFE0B2),
  Color(0xFFFFF9C4),
  Color(0xFFC8E6C9),
  Color(0xFFBBDEFB),
  Color(0xFFE1BEE7),
];

Color noteColor(int index) =>
    noteColors[index >= 0 && index < noteColors.length ? index : 0];
