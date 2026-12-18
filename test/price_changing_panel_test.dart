import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_app/Panels/Settings/price_changing_panel.dart';
import 'package:hotel_app/database/pricing_repository.dart';
import 'package:hotel_app/models/pricing_settings.dart';

/// Reads the default prices; saving fails like a locked database file.
class _FailingPricingRepository extends PricingRepository {
  int saveCalls = 0;

  @override
  PricingSettings getSettings() => PricingRepository.defaults;

  @override
  void saveSettings(PricingSettings settings) {
    saveCalls++;
    throw StateError('database is locked');
  }
}

void main() {
  testWidgets('a failed save shows a message instead of crashing', (
    tester,
  ) async {
    final repository = _FailingPricingRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PriceChangingPanel(pricingRepository: repository)),
      ),
    );

    await tester.tap(find.text('Zapisz cennik'));
    await tester.pump();

    expect(repository.saveCalls, 1);
    expect(
      find.textContaining('Nie udało się zapisać cennika'),
      findsOneWidget,
    );
    expect(find.text('Cennik został zapisany.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
