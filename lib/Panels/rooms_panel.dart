import 'package:flutter/material.dart';
import 'package:hotel_app/Panels/room_details_panel.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/page_header.dart';
import 'package:hotel_app/widgets/room_button.dart';

/// Rooms tab: a grid of room tiles. Clicking a tile swaps the grid for the
/// room's details page; "Wróć do listy pokoi" brings the grid back.
class RoomsPanel extends StatefulWidget {
  const RoomsPanel({super.key, this.roomRepository});

  final RoomRepository? roomRepository;

  @override
  State<RoomsPanel> createState() => _RoomsPanelState();
}

class _RoomsPanelState extends State<RoomsPanel> {
  /// Tiles never get narrower than this; the grid drops a column instead.
  static const double _minTileWidth = 260;

  late final RoomRepository roomRepository =
      widget.roomRepository ?? RoomRepository();
  Room? selectedRoom;

  @override
  Widget build(BuildContext context) {
    final rooms = roomRepository.getAllRooms();
    final today = DateTime.now();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final availableRoomIds = roomRepository
        .getAvaliableRooms(today, tomorrow)
        .map((room) => room.id)
        .toSet();

    final room = selectedRoom;
    if (room != null) {
      return RoomDetailsPanel(
        key: ValueKey(room.id),
        room: room,
        occupied: !availableRoomIds.contains(room.id),
        onBack: () => setState(() => selectedRoom = null),
      );
    }

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Pokoje',
            subtitle: 'Kliknij pokój, aby zobaczyć jego rezerwacje',
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth =
                    constraints.maxWidth - 2 * AppSpacing.lg + AppSpacing.md;
                final columns = (contentWidth / (_minTileWidth + AppSpacing.md))
                    .floor()
                    .clamp(1, 6);
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisExtent: 160,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                  ),
                  itemCount: rooms.length,
                  itemBuilder: (context, index) {
                    final room = rooms[index];
                    return RoomButton(
                      room: room,
                      occupied: !availableRoomIds.contains(room.id),
                      onTap: () => setState(() => selectedRoom = room),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
