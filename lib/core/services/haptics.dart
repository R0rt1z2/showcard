import 'package:flutter/services.dart';

abstract final class Haptics {
  static bool enabled = true;

  static void tap() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void success() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }
}
