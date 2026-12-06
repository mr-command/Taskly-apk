import 'package:flutter/material.dart';

/// Per-note accent palette. Index 0 is the default graphite tone; the rest
/// add a quiet tint to the card and rendered note without breaking the
/// app's monochrome base.
const List<Color> noteAccentColors = [
  Color(0xFF6E6E73),
  Color(0xFF5A7BD6),
  Color(0xFF5BA367),
  Color(0xFFC47FD6),
  Color(0xFFE8853D),
  Color(0xFF4FA0A8),
  Color(0xFFD96A6A),
];

Color noteAccent(int index) {
  if (index < 0 || index >= noteAccentColors.length) {
    return noteAccentColors.first;
  }
  return noteAccentColors[index];
}

extension NoteAccentX on int {
  Color get noteColor => noteAccent(this);

  int get noteColorIndex =>
      (this >= 0 && this < noteAccentColors.length) ? this : 0;
}
