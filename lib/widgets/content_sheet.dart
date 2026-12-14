import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// The big white rounded sheet that holds every main screen, floating over
/// the page background next to the sidebar.
///
/// Screens inside use `Scaffold`; the sheet makes their background white so
/// they sit on the sheet instead of covering it.
class ContentSheet extends StatelessWidget {
  const ContentSheet({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sheetInset),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.sheet,
          borderRadius: AppRadius.sheetAll,
          boxShadow: AppShadows.sheet,
        ),
        child: ClipRRect(
          borderRadius: AppRadius.sheetAll,
          child: Theme(
            data: theme.copyWith(
              scaffoldBackgroundColor: AppColors.sheet,
              canvasColor: AppColors.sheet,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
