import 'package:flutter/material.dart';
import 'package:hotel_app/database/pricing_repository.dart';
import 'package:hotel_app/models/pricing_settings.dart';
import 'package:hotel_app/theme/app_theme.dart';

class PriceChangingPanel extends StatefulWidget {
  const PriceChangingPanel({super.key, this.pricingRepository});

  final PricingRepository? pricingRepository;

  @override
  State<PriceChangingPanel> createState() => _PriceChangingPanelState();
}

class _PriceChangingPanelState extends State<PriceChangingPanel> {
  late final PricingRepository _pricingRepository =
      widget.pricingRepository ?? PricingRepository();
  late final TextEditingController _capacityTwoController;
  late final TextEditingController _capacityFourController;
  late final TextEditingController _extraBedController;

  @override
  void initState() {
    super.initState();
    final settings = _pricingRepository.getSettings();
    _capacityTwoController = TextEditingController(
      text: _plnText(settings.capacityTwoGrosze),
    );
    _capacityFourController = TextEditingController(
      text: _plnText(settings.capacityFourGrosze),
    );
    _extraBedController = TextEditingController(
      text: _plnText(settings.extraBedGrosze),
    );
  }

  @override
  void dispose() {
    _capacityTwoController.dispose();
    _capacityFourController.dispose();
    _extraBedController.dispose();
    super.dispose();
  }

  String _plnText(int grosze) => (grosze / 100).toStringAsFixed(2);

  int? _parseGrosze(String value) {
    final amount = double.tryParse(value.trim().replaceAll(',', '.'));
    if (amount == null || amount.isNaN || amount.isInfinite || amount < 0) {
      return null;
    }
    return (amount * 100).round();
  }

  void _savePricing() {
    final capacityTwo = _parseGrosze(_capacityTwoController.text);
    final capacityFour = _parseGrosze(_capacityFourController.text);
    final extraBed = _parseGrosze(_extraBedController.text);
    if (capacityTwo == null ||
        capacityTwo == 0 ||
        capacityFour == null ||
        capacityFour == 0 ||
        extraBed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wprowadź poprawne ceny w PLN.')),
      );
      return;
    }

    try {
      _pricingRepository.saveSettings(
        PricingSettings(
          capacityTwoGrosze: capacityTwo,
          capacityFourGrosze: capacityFour,
          extraBedGrosze: extraBed,
        ),
      );
    } on ArgumentError {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wprowadź poprawne ceny w PLN.')),
      );
      return;
    } catch (error) {
      // Database errors (e.g. a locked or damaged file) are in English:
      // details go to the console, a plain message to the user.
      debugPrint('Could not save pricing: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nie udało się zapisać cennika. Ceny nie zostały zmienione. '
            'Spróbuj ponownie.',
          ),
        ),
      );
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Cennik został zapisany.')));
  }

  Widget _priceField(
    String label,
    IconData icon,
    TextEditingController controller,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixText: 'PLN / noc',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cennik pokoi', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          _priceField(
            'Pokój 2-osobowy',
            Icons.king_bed_outlined,
            _capacityTwoController,
          ),
          const SizedBox(height: AppSpacing.md),
          _priceField(
            'Pokój 4-osobowy',
            Icons.family_restroom_outlined,
            _capacityFourController,
          ),
          const SizedBox(height: AppSpacing.md),
          _priceField(
            'Dodatkowe łóżko',
            Icons.single_bed_outlined,
            _extraBedController,
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            onPressed: _savePricing,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Zapisz cennik'),
          ),
        ],
      ),
    );
  }
}
