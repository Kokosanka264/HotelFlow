import 'package:flutter/material.dart';

/// Background + foreground pair used for status pills (room / reservation state).
@immutable
class StatusColors {
  const StatusColors({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Single source of truth for every colour used in HotelFlow.
abstract final class AppColors {
  // Brand (blue)
  static const Color primary = Color(0xFF1D4E89);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFDCE9F8);
  static const Color onPrimaryContainer = Color(0xFF0B2A4F);
  static const Color accent = Color(0xFF4F86C6);

  // Surfaces (cool, blue-tinted greys)
  static const Color background = Color(0xFFF2F6FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7FAFD);
  static const Color border = Color(0xFFD9E2EE);
  static const Color scrim = Color(0x660B1A2B);

  // Text (both pass WCAG AA 4.5:1 on [background] and [surface])
  static const Color textPrimary = Color(0xFF1C2B3A);
  static const Color textSecondary = Color(0xFF4A5A6B);

  // Dark navy sidebar (white text on it is > 12:1 contrast)
  static const Color sidebar = Color(0xFF13284A);
  static const Color sidebarSelected = Color(0xFF26457A);
  static const Color sidebarForeground = Color(0xFFF2F6FB);
  static const Color sidebarMuted = Color(0xFFA9BAD3);
  static const Color sidebarIndicator = Color(0xFF8DB8F2);

  // Pastel tiles (room status tiles)
  static const Color tileFree = Color(0xFFF0FAF3);
  static const Color tileFreeBorder = Color(0xFFBFE3CB);
  static const Color tileOccupied = Color(0xFFFDF2F2);
  static const Color tileOccupiedBorder = Color(0xFFF1C4C4);

  // Calendar day shading by number of occupied rooms, from empty to full:
  // none, 1–25%, 26–50%, 51–75%, 76–100%. Use [textPrimary] on the first
  // four and [onPrimary] on the last (both pass WCAG AA).
  static const List<Color> occupancyLevels = [
    Color(0xFFFFFFFF),
    Color(0xFFEAF2FB),
    Color(0xFFC9DCF2),
    Color(0xFF8FB4E0),
    Color(0xFF2F5F99),
  ];

  // Feedback
  static const Color danger = Color(0xFFB3261E);
  static const Color onDanger = Color(0xFFFFFFFF);
  static const Color dangerContainer = Color(0xFFF9DEDC);

  // Statuses
  static const StatusColors free = StatusColors(
    background: Color(0xFFDDF3E4),
    foreground: Color(0xFF23613A),
  );
  static const StatusColors occupied = StatusColors(
    background: Color(0xFFFADCDC),
    foreground: Color(0xFF8C1D1D),
  );
  // Violet, so arrivals stay distinct from the blue brand colour.
  static const StatusColors arrival = StatusColors(
    background: Color(0xFFECE6FB),
    foreground: Color(0xFF4B2E99),
  );
  static const StatusColors current = StatusColors(
    background: Color(0xFFDDF3E4),
    foreground: Color(0xFF23613A),
  );
  static const StatusColors departure = StatusColors(
    background: Color(0xFFFFE6CC),
    foreground: Color(0xFF9A4D00),
  );
}
