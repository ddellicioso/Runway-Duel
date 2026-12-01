import 'package:flutter/material.dart';

/// The pastel palette from the style guide. Change a colour here and it
/// changes everywhere in the app.
///
/// Rule: always Ink text on pastels, never white.
class AppColors {
  AppColors._();

  static const cream = Color(0xFFFFF8F3); // background
  static const ink = Color(0xFF2B2220); // text + outlines (same as the avatar lines)
  static const muted = Color(0xFF6B5E5A); // small details
  static const bubblegum = Color(0xFFF7A8C4); // main buttons, "you"
  static const lilac = Color(0xFFCDB8F0); // secondary, runway
  static const babyBlue = Color(0xFFA9D4F5); // opponent side
  static const mint = Color(0xFFB5EAD7); // win, success
  static const peach = Color(0xFFFFB4A2); // lose, alerts
  static const butter = Color(0xFFFFE49C); // crowns, sparkles, highlights
  static const white = Color(0xFFFFFFFF);
  static const skin = Color(0xFFF2C9A8); // placeholder head
  static const hair = Color(0xFF4A3328); // placeholder hair
}
