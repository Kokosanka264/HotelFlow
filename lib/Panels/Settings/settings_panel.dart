import 'package:flutter/material.dart';
import 'package:hotel_app/database/pricing_repository.dart';
import 'package:hotel_app/Panels/Settings/backup_settings_panel.dart';
import 'package:hotel_app/Panels/Settings/email_settings_panel.dart';
import 'package:hotel_app/Panels/Settings/price_changing_panel.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/sidebar_button.dart';
import 'package:hotel_app/Panels/Settings/reservation_history_panel.dart';
import 'package:hotel_app/database/reservation_repository.dart';

class SettingsPanel extends StatefulWidget {
  const SettingsPanel({
    super.key,
    required this.onClose,
    this.pricingRepository,
    this.reservationRepository,
    this.onDataRestored,
  });

  final VoidCallback onClose;

  /// Called after data was restored from a backup.
  final VoidCallback? onDataRestored;
  final PricingRepository? pricingRepository;
  final ReservationRepository? reservationRepository;
  @override
  State<SettingsPanel> createState() => _SettingsPanelState();
}

class _SettingsPanelState extends State<SettingsPanel> {
  int selectedSection = 1;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md - 4),
                  child: Text(
                    'Ustawienia',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 260,
                        child: Column(
                          children: [
                            SidebarButton(
                              text: 'Cennik',
                              icon: Icons.price_change_rounded,
                              isSelected: selectedSection == 0,
                              onPressed: () {
                                setState(() {
                                  selectedSection = 0;
                                });
                              },
                            ),
                            SidebarButton(
                              text: 'Historia rezerwacji',
                              icon: Icons.history_rounded,
                              isSelected: selectedSection == 1,
                              onPressed: () {
                                setState(() {
                                  selectedSection = 1;
                                });
                              },
                            ),
                            SidebarButton(
                              text: 'Poczta e-mail',
                              icon: Icons.mail_outline_rounded,
                              isSelected: selectedSection == 2,
                              onPressed: () {
                                setState(() {
                                  selectedSection = 2;
                                });
                              },
                            ),
                            SidebarButton(
                              text: 'Kopia zapasowa',
                              icon: Icons.backup_outlined,
                              isSelected: selectedSection == 3,
                              onPressed: () {
                                setState(() {
                                  selectedSection = 3;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const VerticalDivider(width: AppSpacing.xl),
                      Expanded(
                        child: Material(
                          color: AppColors.surface,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.mdAll,
                            side: BorderSide(color: AppColors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: switch (selectedSection) {
                            0 => PriceChangingPanel(
                              pricingRepository: widget.pricingRepository,
                            ),
                            2 => const EmailSettingsPanel(),
                            3 => BackupSettingsPanel(
                              onRestored: widget.onDataRestored,
                            ),
                            _ => ReservationHistoryPanel(
                              reservationRepository:
                                  widget.reservationRepository,
                            ),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: AppSpacing.md,
            right: AppSpacing.md,
            child: IconButton.filledTonal(
              onPressed: widget.onClose,
              tooltip: 'Zamknij ustawienia',
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
