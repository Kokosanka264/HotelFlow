import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Pastel statistic tile: icon in a white circle, a small caption and a big
/// value, e.g. [ (👥) Pojemność / 2 osoby ].
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.colors,
    this.unit,
  });

  final IconData icon;
  final String label;

  /// Shown large ("2", "Tak", "Wolny").
  final String value;

  /// Optional smaller word after the value ("osoby").
  final String? unit;
  final StatusColors colors;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value${unit == null ? '' : ' $unit'}',
      excludeSemantics: true,
      child: Container(
        padding: AppSpacing.tile,
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: AppRadius.mdAll,
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 26, color: colors.foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.statLabel.copyWith(
                      color: colors.foreground,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text.rich(
                    TextSpan(
                      text: value,
                      children: [
                        if (unit != null)
                          TextSpan(
                            text: ' $unit',
                            style: AppTypography.statLabel,
                          ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.statValue.copyWith(
                      color: colors.foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
