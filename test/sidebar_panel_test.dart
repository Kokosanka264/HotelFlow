import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/sidebar_panel.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/sidebar_button.dart';

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Row(
          children: [
            SidebarPanel(
              selectedIndex: selected,
              onPageSelected: (index) => setState(() => selected = index),
            ),
          ],
        ),
      ),
    );
  }
}

double _highlightTop(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(SidebarPanel.highlightKey)).dy;

double _highlightOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find.descendant(
        of: find.byKey(SidebarPanel.highlightKey),
        matching: find.byType(AnimatedOpacity),
      ),
    )
    .opacity;

void main() {
  setUp(() {});

  testWidgets('highlight slides smoothly to the clicked page', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const _Host());

    final start = _highlightTop(tester);

    await tester.tap(find.text('Kalendarz'));
    await tester.pump();
    await tester.pump(AppMotion.duration ~/ 3);
    final middle = _highlightTop(tester);
    await tester.pumpAndSettle();
    final end = _highlightTop(tester);

    // Moved down by three items, passing through the space in between.
    expect(end - start, closeTo(3 * SidebarButton.extent, 0.5));
    expect(middle, greaterThan(start));
    expect(middle, lessThan(end));
    // It lines up with the "Kalendarz" button.
    expect(
      end,
      closeTo(
        tester.getTopLeft(find.byType(SidebarButton).at(3)).dy +
            SidebarButton.verticalGap,
        0.5,
      ),
    );
  });

  testWidgets('highlight fades out while Ustawienia is selected', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const _Host());

    expect(_highlightOpacity(tester), 1);
    await tester.tap(find.text('Ustawienia'));
    await tester.pumpAndSettle();
    expect(_highlightOpacity(tester), 0);

    await tester.tap(find.text('Pokoje'));
    await tester.pumpAndSettle();
    expect(_highlightOpacity(tester), 1);
  });

  testWidgets('fits a short window without overflow', (tester) async {
    tester.view.physicalSize = const Size(1000, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const _Host());
    expect(tester.takeException(), isNull);
  });
}
