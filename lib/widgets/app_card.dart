import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Rounded card that floats on a soft shadow. Optionally clickable,
/// selectable and tinted (pastel tiles).
///
/// Elevated cards have no outline (the shadow separates them); flat cards
/// get a quiet [AppColors.divider] outline so they stay visible on white.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = AppSpacing.card,
    this.color,
    this.borderColor,
    this.elevated = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  /// Soft drop shadow; turn off for cards nested inside other cards.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final BorderSide side;
    if (selected) {
      side = const BorderSide(color: AppColors.primary, width: 2);
    } else if (borderColor != null) {
      side = BorderSide(color: borderColor!);
    } else if (elevated) {
      side = BorderSide.none;
    } else {
      side = const BorderSide(color: AppColors.divider);
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        boxShadow: elevated ? AppShadows.soft : null,
      ),
      child: Material(
        color: selected
            ? AppColors.primaryContainer
            : (color ?? AppColors.surface),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: side,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
