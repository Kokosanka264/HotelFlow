import 'package:flutter/material.dart';

import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/content_sheet.dart';

import 'sidebar_panel.dart';
import 'main_panel.dart';
import 'Settings/settings_panel.dart';

class MainFrame extends StatefulWidget {
  const MainFrame({super.key});

  @override
  State<MainFrame> createState() => _MainFrameState();
}

class _MainFrameState extends State<MainFrame> {
  int selectedIndex = 0;
  bool isSettingsOpen = false;

  /// Changes when data is restored from a backup, so the page behind
  /// Settings is rebuilt and loads the restored data.
  int _dataVersion = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              SidebarPanel(
                onPageSelected: changePage,
                selectedIndex: isSettingsOpen ? 5 : selectedIndex,
              ),
              Expanded(
                child: ContentSheet(
                  child: MainPanel(
                    key: ValueKey(_dataVersion),
                    selectedIndex: selectedIndex,
                  ),
                ),
              ),
            ],
          ),
          // Settings fades in (and gently grows) instead of popping up.
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: AppMotion.duration,
              switchInCurve: AppMotion.curve,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: isSettingsOpen
                  ? Stack(
                      key: const ValueKey('settings-open'),
                      children: [
                        const ModalBarrier(
                          color: AppColors.scrim,
                          dismissible: false,
                        ),
                        Align(
                          alignment: Alignment.center,
                          child: FractionallySizedBox(
                            widthFactor: 0.94,
                            heightFactor: 0.94,
                            child: SettingsPanel(
                              onClose: closeSettings,
                              onDataRestored: () =>
                                  setState(() => _dataVersion++),
                            ),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: ValueKey('settings-closed')),
            ),
          ),
        ],
      ),
    );
  }

  void changePage(int index) {
    if (index == 5) {
      setState(() {
        isSettingsOpen = true;
      });
      return;
    }

    setState(() {
      selectedIndex = index;
      isSettingsOpen = false;
    });
  }

  void closeSettings() {
    setState(() {
      isSettingsOpen = false;
    });
  }
}
