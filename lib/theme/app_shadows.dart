import 'package:flutter/widgets.dart';

/// Soft, blue-tinted shadows. They separate surfaces instead of borders.
abstract final class AppShadows {
  /// Resting cards, stat tiles and the search bar.
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x101D4E89), blurRadius: 30, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x0A1D4E89), blurRadius: 4, offset: Offset(0, 1)),
  ];

  /// List rows: just enough lift to read as separate items.
  static const List<BoxShadow> subtle = [
    BoxShadow(color: Color(0x0F1D4E89), blurRadius: 16, offset: Offset(0, 4)),
  ];

  /// Floating panels (calendar dropdown).
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x261D4E89), blurRadius: 40, offset: Offset(0, 16)),
  ];

  /// The main content sheet floating over the page background.
  static const List<BoxShadow> sheet = [
    BoxShadow(color: Color(0x141D4E89), blurRadius: 40, offset: Offset(0, 12)),
  ];
}
