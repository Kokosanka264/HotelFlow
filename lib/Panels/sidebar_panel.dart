import 'package:flutter/material.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/sidebar_button.dart';

class SidebarPanel extends StatefulWidget {
  final ValueChanged<int> onPageSelected;
  final int selectedIndex;
  const SidebarPanel({
    super.key,
    required this.onPageSelected,
    required this.selectedIndex,
  });

  /// The sliding highlight behind the selected page (used by tests).
  static const Key highlightKey = ValueKey('sidebar-highlight');

  @override
  State<SidebarPanel> createState() => _SidebarPanelState();
}

class _SidebarPanelState extends State<SidebarPanel> {
  List<String> pages = [
    'Nowa rezerwacja',
    'Pokoje',
    'Rezerwacje',
    'Kalendarz',
    'Baza gości',
  ];

  /// Last selected main page; the highlight stays (faded out) there while
  /// Ustawienia is open, so closing Settings fades it back in place.
  late int _highlightIndex = _isMainPageSelected ? widget.selectedIndex : 0;

  bool get _isMainPageSelected =>
      widget.selectedIndex >= 0 && widget.selectedIndex < pages.length;

  @override
  void didUpdateWidget(covariant SidebarPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isMainPageSelected) {
      _highlightIndex = widget.selectedIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final List<IconData> icons = [
      Icons.event_available_rounded,
      Icons.bed_rounded,
      Icons.book_online_rounded,
      Icons.calendar_month_rounded,
      Icons.person_rounded,
    ];

    return Container(
      width: 240,
      color: AppColors.sidebar,
      child: Column(
        children: [
          // HOTELFLOW LOGO
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: const Icon(
                    Icons.hotel_rounded,
                    color: AppColors.onPrimary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: AppSpacing.md - 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "HotelFlow",
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.sidebarForeground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(
            height: 1,
            color: AppColors.sidebarForeground.withValues(alpha: 0.12),
          ),

          // MENU TITLE
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "MENU GŁÓWNE",
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.sidebarMuted,
                ),
              ),
            ),
          ),

          // NAVIGATION BUTTONS with one highlight that slides between them.
          Expanded(
            child: SingleChildScrollView(
              child: Stack(
                children: [
                  AnimatedPositioned(
                    key: SidebarPanel.highlightKey,
                    duration: AppMotion.duration,
                    curve: AppMotion.curve,
                    top:
                        _highlightIndex * SidebarButton.extent +
                        SidebarButton.verticalGap,
                    left: SidebarButton.horizontalInset,
                    right: SidebarButton.horizontalInset,
                    height: SidebarButton.height,
                    child: AnimatedOpacity(
                      duration: AppMotion.duration,
                      curve: AppMotion.curve,
                      // Hidden while Ustawienia (below) is selected.
                      opacity: _isMainPageSelected ? 1 : 0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: SidebarButton.selectedBackground(onDark: true),
                          borderRadius: AppRadius.mdAll,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      for (var index = 0; index < pages.length; index++)
                        SidebarButton(
                          text: pages[index],
                          icon: icons[index],
                          isSelected: widget.selectedIndex == index,
                          onDark: true,
                          paintBackground: false,
                          onPressed: () {
                            widget.onPageSelected(index);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Divider(
            height: 1,
            color: AppColors.sidebarForeground.withValues(alpha: 0.12),
          ),
          const SizedBox(height: AppSpacing.sm),

          SidebarButton(
            text: 'Ustawienia',
            icon: Icons.settings_rounded,
            onDark: true,
            isSelected: widget.selectedIndex == 5,
            onPressed: () {
              widget.onPageSelected(5);
            },
          ),

          // FOOTER
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "HotelFlow v1.0",
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.sidebarMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
