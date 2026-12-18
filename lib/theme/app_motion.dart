import 'package:flutter/animation.dart';

/// One timing for all UI transitions, so the app moves consistently.
abstract final class AppMotion {
  static const Duration duration = Duration(milliseconds: 280);
  static const Curve curve = Curves.easeOutCubic;
}
