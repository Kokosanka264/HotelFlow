import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guests_panel.dart';
import 'package:hotel_app/theme/app_theme.dart';

import 'home_page_panel.dart';
import 'calendar_panel.dart';
import 'reservation_panel.dart';
import 'rooms_panel.dart';

class MainPanel extends StatelessWidget {
  final int selectedIndex;
  const MainPanel({super.key, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Smooth change between pages: the old page fades out while the new
      // one fades in and settles into place.
      body: AnimatedSwitcher(
        duration: AppMotion.duration,
        switchInCurve: AppMotion.curve,
        switchOutCurve: Curves.easeIn,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(selectedIndex),
          child: getCurrentPage(),
        ),
      ),
    );
  }

  Widget getCurrentPage() {
    switch (selectedIndex) {
      case 0:
        return HomePagePanel();
      case 1:
        return const RoomsPanel();
      case 2:
        return ReservationPanel();
      case 3:
        return CalendarPanel();
      case 4:
        return GuestsPanel();
      default:
        return Center(child: Text('Nieznana strona'));
    }
  }
}
