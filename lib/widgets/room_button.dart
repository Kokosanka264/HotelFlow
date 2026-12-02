import 'package:flutter/material.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/app_card.dart';
import 'package:hotel_app/widgets/status_badge.dart';

class RoomButton extends StatelessWidget {
  const RoomButton({
    super.key,
    required this.room,
    required this.occupied,
    required this.onTap,
  });

  final Room room;
  final bool occupied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColors = occupied ? AppColors.occupied : AppColors.free;
    final statusText = occupied ? 'Zajęty' : 'Wolny';

    return AppCard(
      // Pastel tile tinted by status, as in the inspiration dashboards.
      color: occupied ? AppColors.tileOccupied : AppColors.tileFree,
      borderColor: occupied
          ? AppColors.tileOccupiedBorder
          : AppColors.tileFreeBorder,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 4,
        vertical: AppSpacing.md,
      ),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Pokój ${room.roomNumber}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          StatusBadge(
            label: statusText,
            colors: statusColors,
            icon: occupied
                ? Icons.do_not_disturb_on_outlined
                : Icons.check_circle_outline_rounded,
          ),
          Row(
            children: [
              const Icon(
                Icons.people_alt_outlined,
                size: 22,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text('${room.capacity}', style: textTheme.bodyLarge),
              if (room.extraBed) ...[
                const SizedBox(width: AppSpacing.md),
                const Icon(
                  Icons.add_box_outlined,
                  size: 22,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                const Icon(
                  Icons.single_bed_outlined,
                  size: 22,
                  color: AppColors.textSecondary,
                ),
              ],
              const Spacer(),
              Text('rezerwacje >', style: textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
