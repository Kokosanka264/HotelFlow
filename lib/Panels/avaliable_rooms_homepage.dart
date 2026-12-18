import 'package:flutter/material.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';

class AvaliableRoomsView extends StatefulWidget {
  const AvaliableRoomsView({
    super.key,
    required this.checkIn,
    required this.checkOut,
    required this.onRoomPressed,
    this.searchVersion = 0,
    this.roomRepository,
  });

  final DateTime checkIn;
  final DateTime checkOut;

  /// Changes on every new search: the rooms are loaded again and the
  /// selection is cleared, even when the dates are the same.
  final int searchVersion;
  final void Function(Room) onRoomPressed;
  final RoomRepository? roomRepository;

  @override
  State<AvaliableRoomsView> createState() => _AvaliableRoomsViewState();
}

class _AvaliableRoomsViewState extends State<AvaliableRoomsView> {
  late final RoomRepository roomRepository =
      widget.roomRepository ?? RoomRepository();
  List<Room> avaliableRooms = [];
  final List<Room> selectedRooms = [];

  @override
  void didUpdateWidget(covariant AvaliableRoomsView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.checkIn != widget.checkIn ||
        oldWidget.checkOut != widget.checkOut ||
        oldWidget.searchVersion != widget.searchVersion) {
      avaliableRooms = roomRepository.getAvaliableRooms(
        widget.checkIn,
        widget.checkOut,
      );
      selectedRooms.clear();
    }
  }

  @override
  void initState() {
    super.initState();
    avaliableRooms = roomRepository.getAvaliableRooms(
      widget.checkIn,
      widget.checkOut,
    );
  }

  void toggleRoomSelection(Room room) {
    setState(() {
      final selectedIndex = selectedRooms.indexWhere(
        (selectedRoom) => selectedRoom.id == room.id,
      );
      if (selectedIndex == -1) {
        selectedRooms.add(room);
      } else {
        selectedRooms.removeAt(selectedIndex);
      }
    });
    widget.onRoomPressed(room);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (avaliableRooms.isEmpty) {
      return Center(
        child: Text('Brak dostępnych pokoi', style: textTheme.bodyLarge),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      itemCount: avaliableRooms.length,
      itemBuilder: (context, index) {
        final avaliableRoom = avaliableRooms[index];
        final isSelected = selectedRooms.any(
          (selectedRoom) => selectedRoom.id == avaliableRoom.id,
        );

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Material(
            color: isSelected ? AppColors.primaryContainer : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                size: 28,
              ),
              title: Text('Pokój ${avaliableRoom.roomNumber}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_alt_outlined),
                  const SizedBox(width: AppSpacing.xs + 2),
                  Text(
                    avaliableRoom.extraBed
                        ? '${avaliableRoom.capacity} + 1'
                        : '${avaliableRoom.capacity}',
                    style: textTheme.titleMedium,
                  ),
                ],
              ),
              selected: isSelected,
              onTap: () => toggleRoomSelection(avaliableRoom),
            ),
          ),
        );
      },
    );
  }
}
