import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Airbnb-style stay calendar: one or two months side by side, arrival and
/// departure shown as filled circles and the nights in between as a band.
///
/// The widget only draws and reports taps ([onDayTapped]); the parent decides
/// what a tap means (new arrival, departure, …).
class StayRangeCalendar extends StatefulWidget {
  const StayRangeCalendar({
    super.key,
    required this.firstDate,
    required this.lastDate,
    required this.start,
    required this.end,
    required this.onDayTapped,
    this.selectingEnd = false,
  });

  /// Earliest selectable day (usually today).
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime? start;
  final DateTime? end;
  final ValueChanged<DateTime> onDayTapped;

  /// When true (arrival chosen, departure not yet), hovering a later day
  /// previews the stay band.
  final bool selectingEnd;

  @override
  State<StayRangeCalendar> createState() => _StayRangeCalendarState();
}

class _StayRangeCalendarState extends State<StayRangeCalendar> {
  static const double _twoMonthMinWidth = 640;
  static const double _monthGap = AppSpacing.xl + AppSpacing.md;
  static const double _rowHeight = 52;

  late DateTime _visibleMonth = _monthOf(widget.start ?? widget.firstDate);
  DateTime? _hovered;

  static DateTime _monthOf(DateTime date) => DateTime(date.year, date.month);
  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool get _canGoBack => _visibleMonth.isAfter(_monthOf(widget.firstDate));

  bool _canGoForward(int monthsShown) {
    final lastShown = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + monthsShown - 1,
    );
    return lastShown.isBefore(_monthOf(widget.lastDate));
  }

  void _shiftMonths(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final monthsShown = constraints.maxWidth >= _twoMonthMinWidth ? 2 : 1;
        final monthWidth = monthsShown == 2
            ? (constraints.maxWidth - _monthGap) / 2
            : constraints.maxWidth;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < monthsShown; i++) ...[
              if (i > 0) const SizedBox(width: _monthGap),
              SizedBox(
                width: monthWidth,
                child: _buildMonth(
                  context,
                  DateTime(_visibleMonth.year, _visibleMonth.month + i),
                  showBack: i == 0,
                  showForward: i == monthsShown - 1,
                  monthsShown: monthsShown,
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildMonth(
    BuildContext context,
    DateTime month, {
    required bool showBack,
    required bool showForward,
    required int monthsShown,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final leadingBlanks = month.weekday - 1; // Monday first
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final rows = ((leadingBlanks + daysInMonth) / 7).ceil();

    return Column(
      children: [
        SizedBox(
          height: 48,
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: showBack
                    ? IconButton(
                        tooltip: 'Poprzedni miesiąc',
                        onPressed: _canGoBack ? () => _shiftMonths(-1) : null,
                        icon: const Icon(Icons.chevron_left_rounded),
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  PolishDates.monthTitle(month),
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge,
                ),
              ),
              SizedBox(
                width: 48,
                child: showForward
                    ? IconButton(
                        tooltip: 'Następny miesiąc',
                        onPressed: _canGoForward(monthsShown)
                            ? () => _shiftMonths(1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final name in PolishDates.weekdayShort)
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var row = 0; row < rows; row++)
          SizedBox(
            height: _rowHeight,
            child: Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _buildCell(
                      context,
                      month,
                      row * 7 + col - leadingBlanks + 1,
                      daysInMonth,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCell(
    BuildContext context,
    DateTime month,
    int dayNumber,
    int daysInMonth,
  ) {
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox.shrink();
    }

    final day = DateTime(month.year, month.month, dayNumber);
    final first = _day(widget.firstDate);
    final last = _day(widget.lastDate);
    final enabled = !day.isBefore(first) && !day.isAfter(last);

    final start = widget.start == null ? null : _day(widget.start!);
    // While choosing the departure, the hovered day acts as a preview end.
    final previewEnd =
        widget.selectingEnd &&
            widget.end == null &&
            start != null &&
            _hovered != null &&
            _hovered!.isAfter(start)
        ? _hovered
        : null;
    final end = widget.end == null ? previewEnd : _day(widget.end!);
    final isPreview = widget.end == null && previewEnd != null;

    final isStart = start != null && DateUtils.isSameDay(day, start);
    final isEnd = end != null && DateUtils.isSameDay(day, end);
    final hasRange = start != null && end != null && end.isAfter(start);
    final inBetween = hasRange && day.isAfter(start) && day.isBefore(end);
    final isToday = DateUtils.isSameDay(day, DateTime.now());
    final isHovered =
        enabled && _hovered != null && DateUtils.isSameDay(day, _hovered);

    final bandColor = isPreview
        ? AppColors.primaryContainer.withValues(alpha: 0.6)
        : AppColors.primaryContainer;
    final filled = isStart || (isEnd && !isPreview);

    final textTheme = Theme.of(context).textTheme;
    final textColor = !enabled
        ? AppColors.textSecondary.withValues(alpha: 0.45)
        : filled
        ? AppColors.onPrimary
        : AppColors.textPrimary;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = enabled ? day : null),
      onExit: (_) => setState(() => _hovered = null),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => widget.onDayTapped(day) : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final circle = math.min(constraints.maxWidth, _rowHeight - 4);
            return Stack(
              alignment: Alignment.center,
              children: [
                // Band of nights between arrival and departure.
                if (inBetween || (hasRange && (isStart || isEnd)))
                  Positioned(
                    top: 2,
                    bottom: 2,
                    left: isStart ? constraints.maxWidth / 2 : 0,
                    right: isEnd ? constraints.maxWidth / 2 : 0,
                    child: ColoredBox(color: bandColor),
                  ),
                Container(
                  width: circle,
                  height: circle,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppColors.primary : null,
                    border: filled
                        ? null
                        : isHovered || (isEnd && isPreview)
                        ? Border.all(color: AppColors.primary, width: 2)
                        : isToday
                        ? Border.all(color: AppColors.accent, width: 1.5)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$dayNumber',
                    style: textTheme.titleMedium?.copyWith(
                      color: textColor,
                      fontWeight: filled || inBetween
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
