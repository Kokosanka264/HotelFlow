import 'package:flutter/material.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/app_card.dart';

class RoomConfigurationSection extends StatelessWidget {
  const RoomConfigurationSection({
    super.key,
    required this.rooms,
    required this.selectedConfigurations,
    required this.onConfigurationChanged,
    required this.selectedExtraBeds,
    required this.onExtraBedChanged,
    required this.numberOfGuests,
  });

  final List<Room> rooms;
  final Map<int, BedConfigurations> selectedConfigurations;
  final void Function(Room room, BedConfigurations? configuration)
  onConfigurationChanged;
  final Map<int, bool> selectedExtraBeds;
  final void Function(Room room, bool extraBed) onExtraBedChanged;
  final int numberOfGuests;

  int _selectedSpots() {
    return rooms.fold(0, (total, room) {
      final configurationSpots = selectedConfigurations[room.id]?.spots ?? 0;
      final extraBedSpots = selectedExtraBeds[room.id] == true ? 1 : 0;
      return total + configurationSpots + extraBedSpots;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spots = _selectedSpots();
    final enoughSpots = spots >= numberOfGuests;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Konfiguracja pokoi', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        for (final room in rooms) ...[
          _RoomCard(
            key: ValueKey(room.id),
            room: room,
            selected: selectedConfigurations[room.id],
            extraBed: selectedExtraBeds[room.id] ?? false,
            onConfigurationChanged: (configuration) =>
                onConfigurationChanged(room, configuration),
            onExtraBedChanged: (value) => onExtraBedChanged(room, value),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: enoughSpots
                  ? AppColors.free.background
                  : AppColors.background,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  enoughSpots
                      ? Icons.check_circle_rounded
                      : Icons.people_alt_outlined,
                  color: enoughSpots
                      ? AppColors.free.foreground
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('Miejsca do spania:', style: textTheme.bodyLarge),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '$spots / $numberOfGuests',
                  style: textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One room: its bed layouts as large picture tiles, plus the extra bed
/// option for rooms that allow it.
class _RoomCard extends StatelessWidget {
  const _RoomCard({
    super.key,
    required this.room,
    required this.selected,
    required this.extraBed,
    required this.onConfigurationChanged,
    required this.onExtraBedChanged,
  });

  final Room room;
  final BedConfigurations? selected;
  final bool extraBed;
  final ValueChanged<BedConfigurations> onConfigurationChanged;
  final ValueChanged<bool> onExtraBedChanged;

  /// Below this width the bed tiles are stacked instead of side by side.
  static const double _tilesInRowMinWidth = 520;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final options = room.getPossibleBedConfigurations();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: FormField<BedConfigurations>(
        initialValue: selected,
        validator: (value) => value == null && selected == null
            ? 'Wybierz konfigurację łóżek.'
            : null,
        builder: (field) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: AppRadius.smAll,
                    ),
                    child: const Icon(
                      Icons.meeting_room_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Pokój ${room.roomNumber}',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    'do ${_people(room.capacity)}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Układ łóżek', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tiles = [
                    for (final option in options)
                      _BedOptionTile(
                        configuration: option,
                        selected: option == selected,
                        hasError: field.hasError,
                        onTap: () {
                          field.didChange(option);
                          // Clears the "choose a layout" message right away.
                          if (field.hasError) {
                            field.validate();
                          }
                          onConfigurationChanged(option);
                        },
                      ),
                  ];
                  if (constraints.maxWidth < _tilesInRowMinWidth) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.sm),
                          tiles[i],
                        ],
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.sm),
                          Expanded(child: tiles[i]),
                        ],
                      ],
                    ),
                  );
                },
              ),
              if (field.hasError) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Text(
                      field.errorText!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              // Rooms that can't take an extra bed (the 4-person rooms)
              // don't show the option at all.
              if (room.extraBed) ...[
                const SizedBox(height: AppSpacing.md),
                _ExtraBedTile(value: extraBed, onChanged: onExtraBedChanged),
              ],
            ],
          );
        },
      ),
    );
  }
}

String _people(int count) {
  if (count == 1) {
    return '1 osoby';
  }
  return '$count osób';
}

String _sleeps(int count) {
  if (count == 1) {
    return '1 osoba';
  }
  final lastDigit = count % 10;
  final lastTwo = count % 100;
  final few =
      lastDigit >= 2 && lastDigit <= 4 && (lastTwo < 12 || lastTwo > 14);
  return '$count ${few ? 'osoby' : 'osób'}';
}

class _BedOptionTile extends StatelessWidget {
  const _BedOptionTile({
    required this.configuration,
    required this.selected,
    required this.hasError,
    required this.onTap,
  });

  final BedConfigurations configuration;
  final bool selected;
  final bool hasError;
  final VoidCallback onTap;

  static String label(BedConfigurations configuration) {
    return switch (configuration) {
      BedConfigurations.single => 'Pojedyncze łóżko',
      BedConfigurations.twin => 'Dwa oddzielne łóżka',
      BedConfigurations.doubleBed => 'Podwójne łóżko',
      BedConfigurations.fourSingle => 'Cztery pojedyncze łóżka',
      BedConfigurations.doubleAndTwoSingle => 'Podwójne łóżko i dwa pojedyncze',
    };
  }

  /// The beds drawn as icons: a single bed or a double (king) bed each.
  static List<IconData> _bedIcons(BedConfigurations configuration) {
    const single = Icons.single_bed_outlined;
    const wide = Icons.king_bed_outlined;
    return switch (configuration) {
      BedConfigurations.single => [single],
      BedConfigurations.twin => [single, single],
      BedConfigurations.doubleBed => [wide],
      BedConfigurations.fourSingle => [single, single, single, single],
      BedConfigurations.doubleAndTwoSingle => [wide, single, single],
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final iconColor = selected ? AppColors.primary : AppColors.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: AppCard(
        elevated: false,
        selected: selected,
        borderColor: hasError ? AppColors.danger : null,
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final icon in _bedIcons(configuration))
                      Icon(icon, size: 30, color: iconColor),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  // Leaves room for the check mark in the corner.
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  child: Text(
                    label(configuration),
                    style: textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(_sleeps(configuration.spots), style: textTheme.bodySmall),
              ],
            ),
            if (selected)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExtraBedTile extends StatelessWidget {
  const _ExtraBedTile({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      elevated: false,
      selected: value,
      onTap: () => onChanged(!value),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.add_circle_outline_rounded,
            color: value ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dodatkowe łóżko', style: textTheme.titleSmall),
                Text('+1 osoba', style: textTheme.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
