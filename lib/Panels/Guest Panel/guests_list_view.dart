import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/Guest%20Panel/guest_reservations_panel.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/models/guest.dart';
import 'package:hotel_app/theme/app_theme.dart';

class GuestsListView extends StatefulWidget {
  const GuestsListView({super.key, required this.guestRepository});

  final GuestRepository guestRepository;

  @override
  State<GuestsListView> createState() => _GuestsListViewState();
}

class _GuestsListViewState extends State<GuestsListView> {
  String search = '';
  late List<Guest> _guests = widget.guestRepository.getGuestsBySearch(search);

  void _showGuestDetails(Guest guest) {
    showGuestDetailsDialog(
      context,
      guest: guest,
      guestRepository: widget.guestRepository,
    );
  }

  static final ButtonStyle _guestRowStyle = ElevatedButton.styleFrom(
    backgroundColor: AppColors.surface,
    foregroundColor: AppColors.textPrimary,
    elevation: 0,
    minimumSize: const Size.fromHeight(64),
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.mdAll,
      side: BorderSide(color: AppColors.border),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Wyszukaj klienta',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    search = value;
                    _guests = widget.guestRepository.getGuestsBySearch(search);
                  });
                },
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Znaleziono: ${_guests.length}',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _guests.isEmpty
              ? Center(
                  child: Text(
                    'Nie znaleziono gości.',
                    style: textTheme.bodyLarge,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: _guests.length,
                  itemBuilder: (context, index) {
                    final guest = _guests[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
                      child: ElevatedButton(
                        style: _guestRowStyle,
                        onPressed: () => _showGuestDetails(guest),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: AppColors.primaryContainer,
                              foregroundColor: AppColors.primary,
                              child: const Icon(Icons.person_rounded),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                '${guest.name} ${guest.surname}',
                                style: textTheme.titleMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
