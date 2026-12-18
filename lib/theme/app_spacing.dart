import 'package:flutter/widgets.dart';

/// 4-point spacing scale.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Gap between the content sheet and the sidebar / window edges.
  static const double sheetInset = 16;

  /// Minimum height/width of anything clickable.
  static const double minTapTarget = 48;

  static const EdgeInsets page = EdgeInsets.all(lg);
  static const EdgeInsets card = EdgeInsets.all(md);

  /// Inside a pastel stat tile.
  static const EdgeInsets tile = EdgeInsets.all(20);
}
