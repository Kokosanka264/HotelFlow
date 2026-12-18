import 'package:flutter/material.dart';

/// Background + foreground pair used for status pills (room / reservation
/// state) and pastel tiles. Every pair passes WCAG AA (4.5:1).
@immutable
class StatusColors {
  const StatusColors({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Soft accent colours. The base stays navy, light blue and white; these are
/// only for stat tiles, statuses and reservation blocks.
abstract final class AppPastels {
  static const StatusColors sky = StatusColors(
    background: Color(0xFFE0EDFB),
    foreground: Color(0xFF1B4A80),
  );
  static const StatusColors mint = StatusColors(
    background: Color(0xFFDFF3E7),
    foreground: Color(0xFF1E5A38),
  );
  static const StatusColors lavender = StatusColors(
    background: Color(0xFFECE7FB),
    foreground: Color(0xFF45308C),
  );
  static const StatusColors peach = StatusColors(
    background: Color(0xFFFDE8D8),
    foreground: Color(0xFF84420F),
  );
  static const StatusColors rose = StatusColors(
    background: Color(0xFFFBE2E2),
    foreground: Color(0xFF8A1F1F),
  );

  /// Cycled to tell neighbouring reservations apart (e.g. day strips).
  static const List<StatusColors> cycle = [sky, lavender, peach, mint];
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
  /// Page background around the content sheet.
  static const Color background = Color(0xFFEBF1F9);

  /// The big rounded content sheet next to the sidebar.
  static const Color sheet = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF5F8FC);
  static const Color border = Color(0xFFD9E2EE);

  /// Lighter than [border]: dividers and quiet outlines on white.
  static const Color divider = Color(0xFFE6EDF6);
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

  /// One standout tile per screen (white text on it).
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [sidebar, primary],
  );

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

  // Statuses (always shown with text or an icon, never colour alone)
  static const StatusColors free = AppPastels.mint;
  static const StatusColors occupied = AppPastels.rose;
  // Violet, so arrivals stay distinct from the blue brand colour.
  static const StatusColors arrival = AppPastels.lavender;
  static const StatusColors current = AppPastels.mint;
  static const StatusColors departure = AppPastels.peach;
}
