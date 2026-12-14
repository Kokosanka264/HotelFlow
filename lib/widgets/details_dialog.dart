import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Shared building blocks of the "details" popups (reservation, guest):
/// header, folder tabs joined with the content panel, calm section cards,
/// label/value rows and a total bar. Keeping them in one place keeps both
/// popups identical in look and behaviour.

// ── Dialog frame ───────────────────────────────────────────────────────────

class DetailsTab {
  const DetailsTab({
    required this.icon,
    required this.label,
    required this.child,
    this.badge,
    this.fillPanel = false,
  });

  final IconData icon;
  final String label;
  final Widget child;

  /// Small number next to the label, e.g. how many rooms.
  final String? badge;

  /// true → [child] fills the panel (no scrolling); false → it may scroll.
  final bool fillPanel;
}

class DetailsDialog extends StatefulWidget {
  const DetailsDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.tabs,
    this.leadingAction,
    this.onClose,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<DetailsTab> tabs;

  /// Button shown bottom-left (e.g. "Usuń rezerwację", "Zarządzaj gościem").
  final Widget? leadingAction;

  /// Defaults to closing the dialog.
  final VoidCallback? onClose;

  @override
  State<DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<DetailsDialog> {
  int _tab = 0;

  /// Tighter spacing on shorter screens (set in [build]).
  bool _compact = false;

  void _close() {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final textTheme = Theme.of(context).textTheme;
    _compact = screen.height < 820;
    final gap = _compact ? AppSpacing.md : AppSpacing.lg;

    return Dialog(
      insetPadding: _compact ? AppSpacing.card : AppSpacing.page,
      child: SizedBox(
        width: math.min(screen.width * 0.88, 1100),
        height: math.min(screen.height * 0.94, 820),
        child: Padding(
          padding: EdgeInsets.fromLTRB(AppSpacing.xl, gap, AppSpacing.lg, gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(textTheme),
              SizedBox(height: gap),
              _FolderTabs(
                selected: _tab,
                onSelected: (index) => setState(() => _tab = index),
                tabs: widget.tabs,
              ),
              Expanded(child: _buildPanel()),
              SizedBox(height: gap),
              Row(
                children: [
                  ?widget.leadingAction,
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _close,
                    child: const Text('Zamknij'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: AppRadius.mdAll,
          ),
          child: Icon(widget.icon, color: AppColors.primary, size: 30),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: textTheme.headlineSmall),
              const SizedBox(height: 2),
              Text(
                widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Zamknij okno',
          onPressed: _close,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }

  /// Content area; the selected tab is drawn in the same colour and joins it.
  Widget _buildPanel() {
    final tab = widget.tabs[_tab];
    final padding = _compact ? AppSpacing.card : AppSpacing.page;
    return AnimatedContainer(
      duration: _FolderTabs.duration,
      curve: _FolderTabs.curve,
      decoration: const BoxDecoration(
        color: _FolderTabs.panelColor,
        borderRadius: AppRadius.lgAll,
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedSwitcher(
        duration: _FolderTabs.duration,
        switchInCurve: _FolderTabs.curve,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: tab.fillPanel
            ? Padding(key: ValueKey(_tab), padding: padding, child: tab.child)
            : SingleChildScrollView(
                key: ValueKey(_tab),
                padding: padding,
                child: tab.child,
              ),
      ),
    );
  }
}

// ── Folder tabs ────────────────────────────────────────────────────────────

/// Tabs that sit on top of the content panel. The selected one is painted in
/// the panel's colour with curved "flares" at the bottom, so it looks like
/// one piece with the panel; on change that piece slides to the new tab.
class _FolderTabs extends StatelessWidget {
  const _FolderTabs({
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  static const Color panelColor = AppColors.background;
  static const Duration duration = Duration(milliseconds: 320);
  static const Curve curve = Curves.easeOutCubic;

  static const double _height = 60;
  static const double _flare = 16;
  static const double _gap = AppSpacing.sm;

  /// Distance of the first tab from the panel's left edge (clears the
  /// panel's rounded corner).
  static const double _inset = AppRadius.lg + _flare;

  final List<DetailsTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available =
            constraints.maxWidth - 2 * _inset - _gap * (tabs.length - 1);
        final tabWidth = math.min(320.0, available / tabs.length);

        double tabLeft(int index) => _inset + index * (tabWidth + _gap);

        return SizedBox(
          height: _height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // The piece that joins the selected tab with the panel.
              AnimatedPositioned(
                duration: duration,
                curve: curve,
                left: tabLeft(selected) - _flare,
                top: 0,
                width: tabWidth + 2 * _flare,
                // Overlap the panel by 1px so no seam is visible.
                height: _height + 1,
                child: const CustomPaint(
                  painter: _TabShapePainter(
                    color: panelColor,
                    flare: _flare,
                    radius: AppRadius.md,
                  ),
                ),
              ),
              for (var i = 0; i < tabs.length; i++)
                Positioned(
                  left: tabLeft(i),
                  top: 0,
                  width: tabWidth,
                  height: _height,
                  child: _TabLabel(
                    tab: tabs[i],
                    selected: i == selected,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TabLabel extends StatelessWidget {
  const _TabLabel({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final DetailsTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = selected ? AppColors.primary : AppColors.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: _FolderTabs.duration,
                  child: Icon(
                    tab.icon,
                    key: ValueKey(selected),
                    color: color,
                    size: 26,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: _FolderTabs.duration,
                    style: textTheme.titleMedium!.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (tab.badge != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedContainer(
                    duration: _FolderTabs.duration,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.primaryContainer,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(999),
                      ),
                    ),
                    child: Text(
                      tab.badge!,
                      style: textTheme.labelMedium?.copyWith(
                        color: selected
                            ? AppColors.onPrimary
                            : AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tab with rounded top corners and concave bottom "flares" that blend it
/// into the panel below.
class _TabShapePainter extends CustomPainter {
  const _TabShapePainter({
    required this.color,
    required this.flare,
    required this.radius,
  });

  final Color color;
  final double flare;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..arcToPoint(
        Offset(flare, h - flare),
        radius: Radius.circular(flare),
        clockwise: false,
      )
      ..lineTo(flare, radius)
      ..arcToPoint(Offset(flare + radius, 0), radius: Radius.circular(radius))
      ..lineTo(w - flare - radius, 0)
      ..arcToPoint(Offset(w - flare, radius), radius: Radius.circular(radius))
      ..lineTo(w - flare, h - flare)
      ..arcToPoint(
        Offset(w, h),
        radius: Radius.circular(flare),
        clockwise: false,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TabShapePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.flare != flare ||
      oldDelegate.radius != radius;
}

// ── Content pieces ─────────────────────────────────────────────────────────

/// Fills the available height; on very small windows (below
/// [minReadableHeight]) scrolls instead of shrinking the text.
class DetailsFill extends StatelessWidget {
  const DetailsFill({
    super.key,
    required this.child,
    this.minReadableHeight = 400,
  });

  final Widget child;
  final double minReadableHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight >= minReadableHeight) {
          return child;
        }
        return SingleChildScrollView(
          child: SizedBox(height: minReadableHeight, child: child),
        );
      },
    );
  }
}

class DetailField {
  const DetailField({
    required this.label,
    required this.value,
    this.trailing,
    this.singleLine = false,
    this.emptyText = 'Nie podano',
  });

  final String label;

  /// `null` → shown as [emptyText] in grey italics.
  final String? value;

  /// Quiet extra text on the right, e.g. the weekday.
  final String? trailing;

  /// Never break the value (e-mail): one line, "…" and a hover hint.
  final bool singleLine;
  final String emptyText;
}

/// One white card: icon + title header, then rows split by thin lines.
/// Rows share the card height equally, so two cards with the same number of
/// rows line up exactly.
class DetailsSectionCard extends StatelessWidget {
  const DetailsSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.fields,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final List<DetailField> fields;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg - 4,
        AppSpacing.md,
        AppSpacing.lg - 4,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 36,
            child: Row(
              children: [
                Icon(icon, size: 24, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (trailing != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: trailing,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1),
            Expanded(child: _FieldRow(field: fields[i])),
          ],
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field});

  final DetailField field;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final missing = field.value == null;
    final valueStyle =
        (field.singleLine ? textTheme.titleMedium : textTheme.titleLarge)
            ?.copyWith(
              color: missing ? AppColors.textSecondary : AppColors.textPrimary,
              fontStyle: missing ? FontStyle.italic : null,
              fontWeight: missing ? FontWeight.w500 : null,
            );
    final valueText = field.value ?? field.emptyText;

    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        field.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detailLabelStyle(textTheme),
                      ),
                      const SizedBox(height: 2),
                      field.singleLine
                          ? _OneLineWithHint(
                              text: valueText,
                              style: valueStyle,
                              // same line height as the other values, so
                              // rows line up across cards
                              lineHeight:
                                  textTheme.titleLarge!.fontSize! *
                                  textTheme.titleLarge!.height!,
                            )
                          : Text(
                              valueText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: valueStyle,
                            ),
                    ],
                  ),
                ),
                if (field.trailing != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    field.trailing!,
                    style: textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Text kept on one line (never broken mid-word). If it does not fit it ends
/// with "…" and the full text appears in a hover hint.
class _OneLineWithHint extends StatelessWidget {
  const _OneLineWithHint({
    required this.text,
    required this.style,
    required this.lineHeight,
  });

  final String text;
  final TextStyle? style;

  /// Height of the line box, so a smaller font still takes the same room.
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 1,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final Widget label = SizedBox(
          height: lineHeight,
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        );
        if (!painter.didExceedMaxLines) {
          return label;
        }
        return Tooltip(message: text, child: label);
      },
    );
  }
}

/// A total as a full-width summary bar: title and details on the left,
/// the amount large on the right.
class DetailsTotalBar extends StatelessWidget {
  const DetailsTotalBar({
    super.key,
    required this.title,
    required this.details,
    required this.amount,
  });

  final String title;
  final String details;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg - 4,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.payments_outlined,
            size: 24,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: textTheme.titleLarge),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            amount,
            style: textTheme.headlineMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays children out in as many equal columns as fit (each ≥ [minTileWidth]).
class DetailsTileGrid extends StatelessWidget {
  const DetailsTileGrid({
    super.key,
    required this.children,
    required this.minTileWidth,
  });

  final List<Widget> children;
  final double minTileWidth;

  static const double _spacing = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = math.max(
          1,
          math.min(
            children.length,
            ((constraints.maxWidth + _spacing) / (minTileWidth + _spacing))
                .floor(),
          ),
        );
        final tileWidth =
            (constraints.maxWidth - _spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: _spacing,
          runSpacing: _spacing,
          children: [
            for (final child in children)
              SizedBox(width: tileWidth, child: child),
          ],
        );
      },
    );
  }
}

/// Small bold grey label above a value.
TextStyle? detailLabelStyle(TextTheme textTheme) =>
    textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
      letterSpacing: 0.3,
    );

/// Status of a stay relative to today, used for coloured pills.
enum StayStatus { upcoming, current, finished }

StayStatus stayStatusOf(DateTime checkIn, DateTime checkOut) {
  final today = DateUtils.dateOnly(DateTime.now());
  if (today.isBefore(DateUtils.dateOnly(checkIn))) {
    return StayStatus.upcoming;
  }
  if (today.isBefore(DateUtils.dateOnly(checkOut))) {
    return StayStatus.current;
  }
  return StayStatus.finished;
}

extension StayStatusDisplay on StayStatus {
  String get label => switch (this) {
    StayStatus.upcoming => 'Nadchodzący pobyt',
    StayStatus.current => 'Gość w hotelu',
    StayStatus.finished => 'Pobyt zakończony',
  };

  /// Colour only where it means something: green = in the hotel now.
  StatusColors get colors => switch (this) {
    StayStatus.upcoming => const StatusColors(
      background: AppColors.primaryContainer,
      foreground: AppColors.primary,
    ),
    StayStatus.current => AppColors.current,
    StayStatus.finished => const StatusColors(
      background: AppColors.background,
      foreground: AppColors.textSecondary,
    ),
  };

  IconData get icon => switch (this) {
    StayStatus.upcoming => Icons.schedule_rounded,
    StayStatus.current => Icons.hotel_rounded,
    StayStatus.finished => Icons.check_rounded,
  };
}
