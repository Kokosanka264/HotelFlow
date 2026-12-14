import 'package:flutter/widgets.dart';

abstract final class AppRadius {
  /// Inputs, small cells (e.g. calendar days).
  static const double sm = 12;

  /// Cards, tiles, list rows, menu items.
  static const double md = 20;

  /// Dialogs, overlays.
  static const double lg = 28;

  /// Large floating panels (e.g. the stay calendar).
  static const double xl = 32;

  /// The big white content sheet next to the sidebar.
  static const double sheet = 32;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius sheetAll = BorderRadius.all(Radius.circular(sheet));

  /// Fully rounded ends: status pills, chips, segmented controls.
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
}
