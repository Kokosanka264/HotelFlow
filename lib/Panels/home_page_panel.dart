import 'package:hotel_app/Panels/avaliable_rooms_homepage.dart';
import 'package:hotel_app/models/room.dart';
import 'package:flutter/material.dart';
import 'package:hotel_app/database/room_repository.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/database/pricing_repository.dart';
import 'package:hotel_app/Panels/Add Reservation/add_reservation_panel.dart';
import 'package:hotel_app/methods/polish_dates.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:hotel_app/widgets/page_header.dart';
import 'package:hotel_app/widgets/stay_search_bar.dart';

class HomePagePanel extends StatefulWidget {
  HomePagePanel({
    super.key,
    RoomRepository? roomRepository,
    this.reservationRepository,
    this.pricingRepository,
  }) : roomRepository = roomRepository ?? RoomRepository();

  final RoomRepository roomRepository;
  final ReservationRepository? reservationRepository;
  final PricingRepository? pricingRepository;
  @override
  State<HomePagePanel> createState() => _HomePagePanelState();
}

class _HomePagePanelState extends State<HomePagePanel> {
  final TextEditingController _guestController = TextEditingController(
    text: '0',
  );
  late DateTime selectedDateCheckIn = formatedDate(DateTime.now());
  final List<Room> selectedRooms = [];
  late DateTime selectedDateCheckOut = selectedDateCheckIn.add(
    const Duration(days: 1),
  );
  int numberOfGuests = 0;
  int sumOfSpots = 0;
  bool isSearchPressed = false;

  /// Grows with every search, so the room list reloads even when the dates
  /// did not change.
  int _searchVersion = 0;

  @override
  void dispose() {
    _guestController.dispose();
    super.dispose();
  }

  DateTime get today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _openAddReservationForm() async {
    final reservationAdded = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AddReservationPanel(
          checkIn: selectedDateCheckIn,
          checkOut: selectedDateCheckOut,
          numberOfGuests: numberOfGuests,
          selectedRooms: selectedRooms,
          reservationRepository: widget.reservationRepository,
          pricingRepository: widget.pricingRepository,
        );
      },
    );

    if (reservationAdded != true || !mounted) {
      return;
    }

    setState(() {
      selectedDateCheckIn = today;
      selectedDateCheckOut = today.add(const Duration(days: 1));
      selectedRooms.clear();
      sumOfSpots = 0;
      numberOfGuests = 0;
      _guestController.text = '0';
      isSearchPressed = false;
    });
  }

  void _onDatesChanged(DateTime checkIn, DateTime checkOut) {
    setState(() {
      selectedDateCheckIn = formatedDate(checkIn);
      selectedDateCheckOut = formatedDate(checkOut);
      selectedRooms.clear();
      sumOfSpots = 0;
      isSearchPressed = false;
    });
  }

  void _onGuestsChanged(String value) {
    setState(() {
      numberOfGuests = int.tryParse(value) ?? 0;
      selectedRooms.clear();
      sumOfSpots = 0;
      isSearchPressed = false;
    });
  }

  void _search() {
    final checkInDate = formatedDate(selectedDateCheckIn);
    final checkOutDate = formatedDate(selectedDateCheckOut);

    final String? problem;
    if (numberOfGuests <= 0) {
      problem =
          'Podaj liczbę gości – co najmniej 1. '
          'Użyj przycisku „+” przy polu „Goście”.';
    } else if (checkInDate.isBefore(today)) {
      problem =
          'Data przyjazdu nie może być w przeszłości. '
          'Kliknij „Przyjazd” i wybierz daty ponownie.';
    } else if (!checkOutDate.isAfter(checkInDate)) {
      problem = 'Data wyjazdu musi być późniejsza niż data przyjazdu.';
    } else {
      problem = null;
    }

    if (problem != null) {
      showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Niepoprawne dane'),
            content: Text(problem!),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      return;
    }

    setState(() {
      // Every click on "Szukaj" loads the free rooms again, so rooms booked
      // meanwhile disappear. The choice starts again from an empty list.
      _searchVersion++;
      selectedRooms.clear();
      sumOfSpots = 0;
      isSearchPressed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nights = formatedDate(selectedDateCheckOut)
        .difference(formatedDate(selectedDateCheckIn))
        .inDays;

    return Scaffold(
      body: Center(
        child: Column(
          children: [
            const PageHeader(
              title: 'Nowa rezerwacja',
              subtitle:
                  'Wybierz daty pobytu i liczbę gości, '
                  'a potem kliknij „Szukaj”.',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: StaySearchBar(
                checkIn: selectedDateCheckIn,
                checkOut: selectedDateCheckOut,
                firstDate: today,
                guestController: _guestController,
                onDatesChanged: _onDatesChanged,
                onGuestsChanged: _onGuestsChanged,
                onSearch: _search,
              ),
            ),
            if (!isSearchPressed)
              Expanded(child: _buildEmptyState(textTheme))
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg + 4,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md - 4,
                ),
                child: Row(
                  children: [
                    Text('Wolne pokoje', style: textTheme.titleLarge),
                    const SizedBox(width: AppSpacing.md - 4),
                    Flexible(
                      child: Text(
                        '${PolishDates.short(selectedDateCheckIn)} – '
                        '${PolishDates.short(selectedDateCheckOut)} · '
                        '${PolishDates.nights(nights)}',
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: AvaliableRoomsView(
                  checkIn: selectedDateCheckIn,
                  checkOut: selectedDateCheckOut,
                  searchVersion: _searchVersion,
                  roomRepository: widget.roomRepository,
                  onRoomPressed: toggleSelectedRoom,
                ),
              ),
              _buildBottomBar(textTheme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: AppSpacing.page,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.travel_explore_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Tu pojawią się wolne pokoje',
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Text(
                'Kliknij „Przyjazd”, zaznacz w kalendarzu dzień przyjazdu '
                'i wyjazdu, ustaw liczbę gości przyciskami „−” i „+”, '
                'a następnie kliknij „Szukaj”.',
                style: textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(TextTheme textTheme) {
    final enoughSpots = numberOfGuests > 0 && numberOfGuests <= sumOfSpots;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: enoughSpots ? AppColors.tileFree : AppColors.background,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              border: Border.all(
                color: enoughSpots
                    ? AppColors.tileFreeBorder
                    : AppColors.border,
              ),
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
                Text(
                  '$sumOfSpots / $numberOfGuests',
                  style: textTheme.titleLarge,
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            height: 60,
            child: ElevatedButton.icon(
              onPressed: enoughSpots ? _openAddReservationForm : null,
              icon: const Icon(Icons.add_rounded, size: 28),
              label: const Text('Dodaj rezerwację'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              ),
            ),
          ),
        ],
      ),
    );
  }

  DateTime formatedDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  void toggleSelectedRoom(Room room) {
    setState(() {
      final index = selectedRooms.indexWhere(
        (selected) => selected.id == room.id,
      );
      int numberOfSpots = room.getCapacity();
      numberOfSpots += room.hasExtra() ? 1 : 0;
      if (index == -1) {
        selectedRooms.add(room);
        sumOfSpots += numberOfSpots;
      } else {
        selectedRooms.removeAt(index);
        sumOfSpots -= numberOfSpots;
      }
    });
  }
}
