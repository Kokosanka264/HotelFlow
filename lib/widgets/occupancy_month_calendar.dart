import 'package:flutter/material.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Full month grid (Monday first) that fills the space it is given.
///
/// Each day is shaded by how many rooms are occupied that night and also
/// shows the number as text ("12 z 24"), so colour is never the only cue.
/// The widget only draws and reports taps; the parent loads the data.
class OccupancyMonthCalendar extends StatelessWidget {
  const OccupancyMonthCalendar({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.occupiedRooms,
    required this.totalRooms,
    required this.onDaySelected,
  });

  /// Any day of the month to show.
  final DateTime month;
  final DateTime selectedDate;
  final DateTime today;

  /// Occupied rooms per night, keyed by date-only [DateTime]. Missing = 0.
  final Map<DateTime, int> occupiedRooms;
  final int totalRooms;
  final ValueChanged<DateTime> onDaySelected;

  /// Below this inner cell height only the day number is shown.
  static const double _minContentHeightForCount = 60;

  /// Every day shown in the grid: whole weeks from the Monday on or before
  /// the 1st to the Sunday on or after the last day of the month.
  static List<DateTime> visibleDays(DateTime month) {
    final first = DateTime(month.year, month.month);
    final last = DateTime(month.year, month.month + 1, 0);
    final start = DateTime(first.year, first.month, 1 - (first.weekday - 1));
    final dayCount = (last.day + (first.weekday - 1) + (7 - last.weekday));
    return [
      for (var i = 0; i < dayCount; i++)
        DateTime(start.year, start.month, start.day + i),
    ];
  }

  /// 0 = no rooms occupied, 1–4 = up to a quarter, half, three quarters, all.
  static int occupancyLevel(int occupied, int total) {
    if (occupied <= 0 || total <= 0) {
      return 0;
    }
    return ((occupied * 4) / total).ceil().clamp(1, 4);
  }

  @override
  Widget build(BuildContext context) {
    final days = visibleDays(month);
    final weeks = days.length ~/ 7;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: AppColors.surfaceMuted,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              for (final name in PolishDates.weekdayShort)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                    ),
                    child: Text(
                      name,
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1),
        for (var week = 0; week < weeks; week++)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _DayCell(
                      day: days[week * 7 + col],
                      inMonth: days[week * 7 + col].month == month.month,
                      isToday: DateUtils.isSameDay(days[week * 7 + col], today),
                      isSelected: DateUtils.isSameDay(
                        days[week * 7 + col],
                        selectedDate,
                      ),
                      occupied: occupiedRooms[days[week * 7 + col]] ?? 0,
                      totalRooms: totalRooms,
                      showRightBorder: col < 6,
                      showBottomBorder: week < weeks - 1,
                      onTap: () => onDaySelected(days[week * 7 + col]),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.occupied,
    required this.totalRooms,
    required this.showRightBorder,
    required this.showBottomBorder,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final int occupied;
  final int totalRooms;
  final bool showRightBorder;
  final bool showBottomBorder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = OccupancyMonthCalendar.occupancyLevel(occupied, totalRooms);
    final isFull = level == 4;
    final foreground = isFull ? AppColors.onPrimary : AppColors.textPrimary;
    // On the darkest shade the "selected" marks switch to light colours.
    final markColor = isFull ? AppColors.onPrimary : AppColors.primary;
    const border = BorderSide(color: AppColors.border);

    final cell = Material(
      color: AppColors.occupancyLevels[level],
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.accent.withValues(alpha: 0.12),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              right: showRightBorder ? border : BorderSide.none,
              bottom: showBottomBorder ? border : BorderSide.none,
            ),
          ),
          foregroundDecoration: isSelected
              ? BoxDecoration(
                  border: Border.all(
                    color: isFull ? AppColors.sidebarIndicator : markColor,
                    width: 3,
                  ),
                )
              : null,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs + 2,
            AppSpacing.xs + 2,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final showCount =
                  occupied > 0 &&
                  constraints.maxHeight >=
                      OccupancyMonthCalendar._minContentHeightForCount;
              // Clips instead of overflowing when the window is very short.
              return SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? markColor : null,
                        border: isToday && !isSelected
                            ? Border.all(color: markColor, width: 2)
                            : null,
                      ),
                      child: Text(
                        '${day.day}',
                        style: textTheme.titleMedium?.copyWith(
                          color: isSelected
                              ? (isFull
                                    ? AppColors.primary
                                    : AppColors.onPrimary)
                              : foreground,
                        ),
                      ),
                    ),
                    if (showCount)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.xs,
                          top: AppSpacing.xs,
                        ),
                        child: Text(
                          '$occupied z $totalRooms',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${PolishDates.dayTitle(day)}: zajęte $occupied z $totalRooms pokoi',
      excludeSemantics: true,
      child: Opacity(opacity: inMonth ? 1 : 0.45, child: cell),
    );
  }
}

/// "Zajęte pokoje: ▢ brak ▢ 1–6 ▢ 7–12 ▢ 13–18 ▢ 19–24"
class OccupancyLegend extends StatelessWidget {
  const OccupancyLegend({super.key, required this.totalRooms});

  final int totalRooms;

  String _rangeLabel(int level) {
    if (level == 0) {
      return 'brak';
    }
    final from = ((level - 1) * totalRooms) ~/ 4 + 1;
    final to = (level * totalRooms) ~/ 4;
    return from >= to ? '$to' : '$from–$to';
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Zajęte pokoje:', style: style),
        for (var level = 0; level < AppColors.occupancyLevels.length; level++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: AppColors.occupancyLevels[level],
                  border: Border.all(color: AppColors.border),
                  borderRadius: const BorderRadius.all(Radius.circular(5)),
                ),
              ),
              const SizedBox(width: AppSpacing.xs + 2),
              Text(_rangeLabel(level), style: style),
            ],
          ),
      ],
    );
  }
}
