import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/stay_range_calendar.dart';

enum _Segment { none, checkIn, checkOut }

/// One-line, Airbnb-style search bar:
/// [ Przyjazd | Wyjazd | Goście − n + | Szukaj ].
///
/// Clicking "Przyjazd" or "Wyjazd" opens a two-month calendar right under the
/// bar. The first click picks the arrival, the second the departure; the
/// nights in between are highlighted. Closing the calendar (Gotowe, Esc or a
/// click outside) applies the chosen dates.
class StaySearchBar extends StatefulWidget {
  const StaySearchBar({
    super.key,
    required this.checkIn,
    required this.checkOut,
    required this.firstDate,
    required this.guestController,
    required this.onDatesChanged,
    required this.onGuestsChanged,
    required this.onSearch,
  });

  /// Key of the guest-count text field (used by tests).
  static const Key guestFieldKey = ValueKey('stay-search-bar-guests');

  final DateTime checkIn;
  final DateTime checkOut;
  final DateTime firstDate;
  final TextEditingController guestController;
  final void Function(DateTime checkIn, DateTime checkOut) onDatesChanged;
  final ValueChanged<String> onGuestsChanged;
  final VoidCallback onSearch;

  @override
  State<StaySearchBar> createState() => _StaySearchBarState();
}

class _StaySearchBarState extends State<StaySearchBar> {
  static const double _barHeight = 84;

  /// Below this width: icon-only search button, dates without the year.
  static const double _compactWidth = 700;

  /// From this width up: icons next to "Przyjazd" / "Wyjazd".
  static const double _iconsWidth = 980;
  static const int _maxGuests = 99;

  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _barKey = GlobalKey();
  final _tapGroup = Object();

  _Segment _active = _Segment.none;
  DateTime? _draftStart;
  DateTime? _draftEnd;

  DateTime get _lastDate =>
      widget.firstDate.add(const Duration(days: 10 * 365));

  bool get _isOpen => _active != _Segment.none;

  // ── Calendar open / close ──────────────────────────────────────────────

  void _open(_Segment segment) {
    setState(() {
      if (!_isOpen) {
        _draftStart = widget.checkIn;
        _draftEnd = widget.checkOut;
      }
      _active = segment;
    });
    _portal.show();
  }

  void _close() {
    if (!_isOpen) {
      return;
    }
    final start = _draftStart;
    if (start != null) {
      var end = _draftEnd;
      // Only the arrival picked: assume a one-night stay.
      if (end == null || !end.isAfter(start)) {
        end = start.add(const Duration(days: 1));
      }
      if (!DateUtils.isSameDay(start, widget.checkIn) ||
          !DateUtils.isSameDay(end, widget.checkOut)) {
        widget.onDatesChanged(start, end);
      }
    }
    _portal.hide();
    setState(() {
      _active = _Segment.none;
    });
  }

  void _clearDates() {
    setState(() {
      _draftStart = null;
      _draftEnd = null;
      _active = _Segment.checkIn;
    });
  }

  void _onDayTapped(DateTime day) {
    setState(() {
      final start = _draftStart;
      final pickingEnd =
          _active == _Segment.checkOut && start != null && day.isAfter(start);
      if (pickingEnd) {
        _draftEnd = day;
        // Both dates chosen: apply right away, keep the band visible.
        widget.onDatesChanged(start, day);
        _active = _Segment.checkIn;
      } else {
        _draftStart = day;
        _draftEnd = null;
        _active = _Segment.checkOut;
      }
    });
  }

  // ── Guests ─────────────────────────────────────────────────────────────

  int get _guests => int.tryParse(widget.guestController.text) ?? 0;

  void _setGuests(int value) {
    widget.guestController.text = '${value.clamp(0, _maxGuests)}';
    widget.onGuestsChanged(widget.guestController.text);
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      groupId: _tapGroup,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: _buildCalendarPanel,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return _buildBar(
                context,
                compact: constraints.maxWidth < _compactWidth,
                showIcons: constraints.maxWidth >= _iconsWidth,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBar(
    BuildContext context, {
    required bool compact,
    required bool showIcons,
  }) {
    final shownStart = _isOpen ? _draftStart : widget.checkIn;
    final shownEnd = _isOpen ? _draftEnd : widget.checkOut;

    return Container(
      key: _barKey,
      height: _barHeight,
      padding: const EdgeInsets.all(AppSpacing.xs + 2),
      decoration: BoxDecoration(
        color: _isOpen ? AppColors.background : AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Expanded(
            flex: compact ? 4 : 5,
            child: _DateSegment(
              label: 'Przyjazd',
              value: shownStart == null
                  ? 'Wybierz datę'
                  : PolishDates.short(shownStart, withYear: !compact),
              icon: showIcons ? Icons.login_rounded : null,
              active: _active == _Segment.checkIn,
              compact: compact,
              onTap: () => _open(_Segment.checkIn),
            ),
          ),
          _divider(),
          Expanded(
            flex: compact ? 4 : 5,
            child: _DateSegment(
              label: 'Wyjazd',
              value: shownEnd == null
                  ? 'Wybierz datę'
                  : PolishDates.short(shownEnd, withYear: !compact),
              icon: showIcons ? Icons.logout_rounded : null,
              active: _active == _Segment.checkOut,
              compact: compact,
              onTap: () => _open(
                _draftStart == null && _isOpen
                    ? _Segment.checkIn
                    : _Segment.checkOut,
              ),
            ),
          ),
          _divider(),
          Expanded(
            flex: compact ? 7 : 6,
            child: _buildGuests(context, compact),
          ),
          SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
          _buildSearchButton(compact),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: _barHeight / 2, color: AppColors.border);

  Widget _buildGuests(BuildContext context, bool compact) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: compact ? AppSpacing.md : AppSpacing.lg,
        right: AppSpacing.xs,
      ),
      child: ListenableBuilder(
        listenable: widget.guestController,
        builder: (context, _) {
          final guests = _guests;
          return Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Goście',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _labelStyle(textTheme),
                    ),
                    const SizedBox(height: 2),
                    SizedBox(
                      // Same line height as the date values, so labels line up.
                      height:
                          textTheme.titleMedium!.fontSize! *
                          (textTheme.titleMedium!.height ?? 1.2),
                      child: TextField(
                        key: StaySearchBar.guestFieldKey,
                        controller: widget.guestController,
                        style: textTheme.titleMedium,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        decoration: const InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onTap: _close,
                        onChanged: widget.onGuestsChanged,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundStepButton(
                icon: Icons.remove_rounded,
                tooltip: 'Mniej gości',
                onPressed: guests > 0 ? () => _setGuests(_guests - 1) : null,
              ),
              SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
              _RoundStepButton(
                icon: Icons.add_rounded,
                tooltip: 'Więcej gości',
                onPressed: guests < _maxGuests
                    ? () => _setGuests(_guests + 1)
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchButton(bool compact) {
    void search() {
      _close();
      widget.onSearch();
    }

    if (compact) {
      return SizedBox.square(
        dimension: _barHeight - 16,
        child: IconButton.filled(
          tooltip: 'Szukaj',
          onPressed: search,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
          ),
          icon: const Icon(Icons.search_rounded, size: 30),
        ),
      );
    }
    return SizedBox(
      height: _barHeight - 16,
      child: ElevatedButton.icon(
        onPressed: search,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg + 4),
        ),
        icon: const Icon(Icons.search_rounded, size: 26),
        label: const Text('Szukaj'),
      ),
    );
  }

  // ── Calendar panel (shown in the overlay, right under the bar) ────────

  Widget _buildCalendarPanel(BuildContext context) {
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    final barWidth = box?.size.width ?? 600;
    final barBottom = box == null
        ? 0.0
        : box.localToGlobal(Offset.zero).dy + box.size.height;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final maxHeight = math.max(
      260.0,
      screenHeight - barBottom - AppSpacing.md - AppSpacing.lg,
    );

    return CompositedTransformFollower(
      link: _link,
      showWhenUnlinked: false,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, AppSpacing.md - 4),
      child: Align(
        alignment: Alignment.topLeft,
        child: TapRegion(
          groupId: _tapGroup,
          onTapOutside: (_) => _close(),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): _close,
            },
            child: Focus(
              autofocus: true,
              child: SizedBox(
                width: math.min(barWidth, 960),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  // Shadow outside, rounded clip inside.
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.xlAll,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.raised,
                    ),
                    child: ClipRRect(
                      borderRadius: AppRadius.xlAll,
                      child: Material(
                        type: MaterialType.transparency,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.lg,
                            AppSpacing.xl,
                            AppSpacing.lg,
                          ),
                          child: _buildPanelContent(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPanelContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final start = _draftStart;
    final end = _draftEnd;

    final String title;
    final String subtitle;
    if (start == null) {
      title = 'Wybierz dzień przyjazdu';
      subtitle = 'Kliknij w kalendarzu pierwszy dzień pobytu.';
    } else if (end == null) {
      title = 'Wybierz dzień wyjazdu';
      subtitle = 'Przyjazd: ${PolishDates.short(start)}';
    } else {
      title = PolishDates.nights(end.difference(start).inDays);
      subtitle = '${PolishDates.short(start)} – ${PolishDates.short(end)}';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        StayRangeCalendar(
          firstDate: widget.firstDate,
          lastDate: _lastDate,
          start: start,
          end: end,
          selectingEnd: _active == _Segment.checkOut,
          onDayTapped: _onDayTapped,
        ),
        const SizedBox(height: AppSpacing.md),
        const Divider(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            TextButton(
              onPressed: start == null ? null : _clearDates,
              child: const Text('Wyczyść daty'),
            ),
            ElevatedButton(onPressed: _close, child: const Text('Gotowe')),
          ],
        ),
      ],
    );
  }
}

/// One clickable half of the date area ("Przyjazd" / "Wyjazd").
class _DateSegment extends StatelessWidget {
  const _DateSegment({
    required this.label,
    required this.value,
    required this.icon,
    required this.active,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;
  final bool active;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: active ? AppColors.surface : Colors.transparent,
      shape: const StadiumBorder(),
      elevation: active ? 3 : 0,
      shadowColor: AppColors.primary.withValues(alpha: 0.25),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.md : AppSpacing.lg,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: AppColors.primary, size: 26),
                const SizedBox(width: AppSpacing.md - 4),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _labelStyle(textTheme),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundStepButton extends StatelessWidget {
  const _RoundStepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: IconButton.outlined(
        tooltip: tooltip,
        onPressed: onPressed,
        iconSize: 26,
        style: IconButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(
            color: onPressed == null ? AppColors.border : AppColors.primary,
            width: 1.5,
          ),
        ),
        icon: Icon(icon),
      ),
    );
  }
}

TextStyle? _labelStyle(TextTheme textTheme) => textTheme.bodySmall?.copyWith(
  fontWeight: FontWeight.w700,
  color: AppColors.textSecondary,
  letterSpacing: 0.2,
);
