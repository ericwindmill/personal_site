import 'dart:ui';

const sky = Color(0xFF0A0714);
const cream = Color(0xFFF6F0FF);
const soft = Color(0xFFC9BDE8);
const staffLine = Color(0xFF8379AE);
const restColor = Color(0xFFA79DCB);
const gold = Color(0xFFFFE066);
const bad = Color(0xFFFF4D6A);

/// One color for each letter, from C to B.
const _pitches = [
  Color(0xFFFF8F86),
  Color(0xFFFFB36B),
  Color(0xFFFFE066),
  Color(0xFF9BEE7C),
  Color(0xFF7FD8FF),
  Color(0xFFA9B0FF),
  Color(0xFFDCA0FF),
];

/// The color of a letter, counted from C.
Color letterColor(int letter) => _pitches[letter];

/// The color of a note on the staff. The bottom line is E, two letters after C.
Color pitchColor(int step) => _pitches[(step + 2) % 7];

const rainbow = [
  Color(0xFFFF5A78),
  Color(0xFFFF9A3C),
  Color(0xFFFFE14A),
  Color(0xFF7BE86A),
  Color(0xFF4FB4FF),
  Color(0xFFA45CFF),
];
