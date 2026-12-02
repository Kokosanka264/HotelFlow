import 'package:flutter/widgets.dart';

abstract final class AppRadius {
  /// Inputs, status pills.
  static const double sm = 12;

  /// Cards, tiles, menu items.
  static const double md = 16;

  /// Dialogs, overlays.
  static const double lg = 24;

  /// Large floating panels (e.g. the stay calendar).
  static const double xl = 28;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
}
