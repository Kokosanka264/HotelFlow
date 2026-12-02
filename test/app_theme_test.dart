import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/theme/app_theme.dart';

void main() {
  final theme = AppTheme.light;

  test('uses Inter as the app font', () {
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Inter');
    expect(theme.textTheme.titleLarge!.fontFamily, 'Inter');
  });

  test('body text is at least 16 px and form input 18 px', () {
    expect(theme.textTheme.bodyMedium!.fontSize, 16);
    expect(theme.textTheme.bodyLarge!.fontSize, 18);
    expect(theme.textTheme.bodySmall!.fontSize, greaterThanOrEqualTo(15));
  });

  test('uses brand colours', () {
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.colorScheme.error, AppColors.danger);
  });

  test('buttons are at least 48 px tall', () {
    final minSize = theme.elevatedButtonTheme.style!.minimumSize!.resolve(
      <WidgetState>{},
    );
    expect(minSize!.height, greaterThanOrEqualTo(AppSpacing.minTapTarget));
  });

  test('clicks show no ripple circle', () {
    expect(theme.splashFactory, NoSplash.splashFactory);
    expect(theme.splashColor, Colors.transparent);
    expect(theme.highlightColor, Colors.transparent);
    // Button themes must not bring their own ripple back.
    expect(theme.elevatedButtonTheme.style!.splashFactory, isNull);
    expect(theme.textButtonTheme.style!.splashFactory, isNull);
    expect(theme.outlinedButtonTheme.style!.splashFactory, isNull);
  });

  testWidgets('pressing a button paints no ink splash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: ElevatedButton(onPressed: () {}, child: const Text('OK')),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('OK')),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final ink = Material.of(tester.element(find.text('OK')));
    expect(ink, isNot(paints..circle()));

    await gesture.up();
    await tester.pumpAndSettle();
  });
}
