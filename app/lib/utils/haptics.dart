import 'package:flutter/services.dart';

/// Small vibrations make the app feel like a phone app, not a website.
class Haptics {
  Haptics._();

  /// Tapping a chip, picking a head, countdown ticks.
  static Future<void> tick() => HapticFeedback.selectionClick();

  /// A vote: the card flies away.
  static Future<void> vote() => HapticFeedback.lightImpact();

  /// Photo taken, opponent found.
  static Future<void> bump() => HapticFeedback.mediumImpact();

  /// You won (or lost) a duel.
  static Future<void> big() => HapticFeedback.heavyImpact();
}
