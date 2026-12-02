import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

class SidebarButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onPressed;

  /// True on the dark navy main sidebar, false on light panels (Settings).
  final bool onDark;

  /// When false the selected background is not drawn here, because the
  /// parent draws one sliding highlight behind all buttons.
  final bool paintBackground;

  /// Height of the button itself; [extent] includes the vertical gap.
  static const double height = 56;
  static const double verticalGap = AppSpacing.xs;
  static const double extent = height + 2 * verticalGap;
  static const double horizontalInset = AppSpacing.md - 4;

  const SidebarButton({
    super.key,
    required this.text,
    required this.icon,
    required this.isSelected,
    required this.onPressed,
    this.onDark = false,
    this.paintBackground = true,
  });

  static Color selectedBackground({required bool onDark}) =>
      onDark ? AppColors.sidebarSelected : AppColors.primaryContainer;

  @override
  Widget build(BuildContext context) {
    final Color foreground;
    if (onDark) {
      foreground = isSelected
          ? AppColors.sidebarForeground
          : AppColors.sidebarMuted;
    } else {
      foreground = isSelected ? AppColors.primary : AppColors.textPrimary;
    }
    final background = paintBackground && isSelected
        ? selectedBackground(onDark: onDark)
        : selectedBackground(onDark: onDark).withValues(alpha: 0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: horizontalInset,
        vertical: verticalGap,
      ),
      child: AnimatedContainer(
        duration: AppMotion.duration,
        curve: AppMotion.curve,
        height: height,
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.mdAll,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppRadius.mdAll,
            hoverColor: onDark
                ? AppColors.sidebarSelected.withValues(alpha: 0.45)
                : AppColors.primaryContainer.withValues(alpha: 0.5),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.md - 2),
                TweenAnimationBuilder<Color?>(
                  duration: AppMotion.duration,
                  curve: AppMotion.curve,
                  tween: ColorTween(end: foreground),
                  builder: (context, color, _) =>
                      Icon(icon, color: color, size: 26),
                ),
                const SizedBox(width: AppSpacing.md - 4),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: AppMotion.duration,
                    curve: AppMotion.curve,
                    style: Theme.of(context).textTheme.titleMedium!.copyWith(
                      color: foreground,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                    child: Text(text, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
