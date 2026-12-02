import 'package:flutter/widgets.dart';

/// Soft, blue-tinted shadows (cards float gently instead of heavy borders).
abstract final class AppShadows {
  /// Resting cards and the search bar.
  static const List<BoxShadow> soft = [
    BoxShadow(color: Color(0x141D4E89), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Floating panels (calendar dropdown).
  static const List<BoxShadow> raised = [
    BoxShadow(color: Color(0x261D4E89), blurRadius: 40, offset: Offset(0, 16)),
  ];
}
