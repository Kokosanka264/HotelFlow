import 'package:flutter/material.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Opens a dialog to jump straight to a month and year.
/// Returns the first day of the chosen month, or null when cancelled.
Future<DateTime?> showMonthYearPicker(
  BuildContext context, {
  required DateTime initialMonth,
  required DateTime today,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) =>
        MonthYearPickerDialog(initialMonth: initialMonth, today: today),
  );
}

/// Year with arrows on top, the 12 months as large buttons below.
class MonthYearPickerDialog extends StatefulWidget {
  const MonthYearPickerDialog({
    super.key,
    required this.initialMonth,
    required this.today,
  });

  final DateTime initialMonth;
  final DateTime today;

  @override
  State<MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<MonthYearPickerDialog> {
  late int year = widget.initialMonth.year;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.sm);

    return AlertDialog(
      title: const Text('Wybierz miesiąc i rok'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Poprzedni rok',
                  onPressed: () => setState(() => year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    '$year',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Następny rok',
                  onPressed: () => setState(() => year++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (var row = 0; row < 4; row++)
              Padding(
                padding: EdgeInsets.only(bottom: row < 3 ? AppSpacing.sm : 0),
                child: Row(
                  children: [
                    for (var col = 0; col < 3; col++) ...[
                      if (col > 0) const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _monthButton(row * 3 + col + 1, buttonPadding),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            DateTime(widget.today.year, widget.today.month),
          ),
          child: const Text('Bieżący miesiąc'),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Anuluj'),
        ),
      ],
    );
  }

  Widget _monthButton(int month, EdgeInsets padding) {
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(PolishDates.monthNames[month - 1]),
    );
    void choose() => Navigator.pop(context, DateTime(year, month));

    final isShown =
        year == widget.initialMonth.year && month == widget.initialMonth.month;
    if (isShown) {
      return ElevatedButton(
        onPressed: choose,
        style: ElevatedButton.styleFrom(padding: padding),
        child: label,
      );
    }

    final isCurrent = year == widget.today.year && month == widget.today.month;
    return OutlinedButton(
      onPressed: choose,
      style: OutlinedButton.styleFrom(
        padding: padding,
        // The current month keeps the strong outline; the others are quieter.
        side: BorderSide(
          color: isCurrent ? AppColors.primary : AppColors.border,
          width: isCurrent ? 2 : 1.5,
        ),
      ),
      child: label,
    );
  }
}
