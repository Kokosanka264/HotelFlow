import 'package:flutter/material.dart';
import 'package:hotel_app/database/calendar_date.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/database/pricing_repository.dart';
import 'package:hotel_app/database/reservation_repository.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/email/email_sender.dart';
import 'package:hotel_app/email/smtp_email_sender.dart';
import 'package:hotel_app/email/reservation_confirmation_email.dart';
import 'package:hotel_app/models/bed_configuration.dart';
import 'package:hotel_app/models/guest.dart';
import 'package:hotel_app/models/reservation.dart';
import 'package:hotel_app/models/room.dart';
import 'package:hotel_app/widgets/email_preview_dialog.dart';
import 'package:hotel_app/Panels/Add%20Reservation/reservation_guest_stage.dart';
import 'package:hotel_app/Panels/Add Reservation/reservation_price_stage.dart';
import 'package:hotel_app/Panels/Add%20Reservation/reservation_room_stage.dart';
import 'package:hotel_app/methods/error_messages.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

class AddReservationPanel extends StatefulWidget {
  const AddReservationPanel({
    super.key,
    required this.checkIn,
    required this.checkOut,
    required this.numberOfGuests,
    required this.selectedRooms,
    this.reservationRepository,
    this.guestRepository,
    this.pricingRepository,
    this.emailSender,
  });

  final DateTime checkIn;
  final DateTime checkOut;
  final int numberOfGuests;
  final List<Room> selectedRooms;
  final ReservationRepository? reservationRepository;
  final GuestRepository? guestRepository;
  final PricingRepository? pricingRepository;

  /// Sends the confirmation e-mail. Defaults to [ConfiguredEmailSender]:
  /// the hotel mailbox if sending is turned on in Settings, otherwise test
  /// mode (nothing is sent, a preview is saved).
  final EmailSender? emailSender;

  @override
  State<AddReservationPanel> createState() => _AddReservationPanelState();
}

class _AddReservationPanelState extends State<AddReservationPanel> {
  final _selectedConfigurations = <int, BedConfigurations>{};
  final _selectedExtraBeds = <int, bool>{};
  final _stageFormKeys = List.generate(3, (_) => GlobalKey<FormState>());
  late final _reservationRepository =
      widget.reservationRepository ?? ReservationRepository();
  late final _guestRepository = widget.guestRepository ?? GuestRepository();
  late final EmailSender _emailSender =
      widget.emailSender ?? ConfiguredEmailSender();
  late final _pricingSettings =
      (widget.pricingRepository ?? PricingRepository()).getSettings();
  final _roomRateControllers = <int, TextEditingController>{};
  final _extraBedRateControllers = <int, TextEditingController>{};
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  int _stage = 0;
  bool _isSubmitting = false;

  /// Existing guest the user confirmed after the guest data step, or null
  /// to add a new guest.
  int? _existingGuestId;

  /// The e-mail and phone that [_existingGuestId] was decided for.
  String? _checkedGuestContact;

  @override
  void initState() {
    super.initState();
    for (final room in widget.selectedRooms) {
      _roomRateControllers[room.id] = TextEditingController(
        text: _plnText(_pricingSettings.roomRateForCapacity(room.capacity)),
      );
      _extraBedRateControllers[room.id] = TextEditingController(
        text: _plnText(_pricingSettings.extraBedGrosze),
      );
    }
  }

  String _plnText(int grosze) => (grosze / 100).toStringAsFixed(2);

  int? _parseGrosze(String value) {
    final amount = double.tryParse(value.trim().replaceAll(',', '.'));
    if (amount == null || amount.isNaN || amount.isInfinite || amount < 0) {
      return null;
    }
    return (amount * 100).round();
  }

  int _numberOfNights() =>
      calendarDate(widget.checkOut)
          .difference(calendarDate(widget.checkIn))
          .inDays;

  int? _calculateTotalGrosze() {
    var nightlyTotal = 0;
    for (final room in widget.selectedRooms) {
      final roomRate = _parseGrosze(_roomRateControllers[room.id]!.text);
      final extraBedRate = _parseGrosze(
        _extraBedRateControllers[room.id]!.text,
      );
      if (roomRate == null || extraBedRate == null) {
        return null;
      }
      nightlyTotal += roomRate;
      if (_selectedExtraBeds[room.id] == true) {
        nightlyTotal += extraBedRate;
      }
    }
    return nightlyTotal * _numberOfNights();
  }

  int _selectedSpots() {
    return widget.selectedRooms.fold(0, (total, room) {
      final configurationSpots = _selectedConfigurations[room.id]?.spots ?? 0;
      final extraBedSpots = _selectedExtraBeds[room.id] == true ? 1 : 0;
      return total + configurationSpots + extraBedSpots;
    });
  }

  bool get _hasEnoughSpots => _selectedSpots() >= widget.numberOfGuests;

  bool _validateCurrentStage() {
    final isValid = _stageFormKeys[_stage].currentState?.validate() ?? false;
    if (!isValid) {
      return false;
    }
    if (_stage == 0 &&
        (widget.numberOfGuests <= 0 ||
            !calendarDate(widget.checkOut)
                .isAfter(calendarDate(widget.checkIn)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Przed przejściem dalej popraw daty i liczbę gości.'),
        ),
      );
      return false;
    }
    if (_stage == 1 && !_hasEnoughSpots) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Wybrane pokoje mają za mało miejsc dla wszystkich gości.',
          ),
        ),
      );
      return false;
    }
    return true;
  }

  String? get _email {
    final text = _emailController.text.trim();
    return text.isEmpty ? null : text;
  }

  String? get _phoneNumber {
    final text = _phoneController.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _goNext() async {
    if (!_validateCurrentStage()) {
      return;
    }
    if (_stage == 0) {
      final bool guestChecked;
      try {
        guestChecked = await _checkExistingGuest();
      } on SqliteException catch (error) {
        debugPrint('Could not look up existing guests: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Nie udało się sprawdzić gości w bazie. Spróbuj ponownie.',
              ),
            ),
          );
        }
        return;
      }
      if (!guestChecked) {
        return;
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _stage++;
    });
  }

  /// After the guest data step: if the e-mail or phone matches guests
  /// already in the database, asks whether it is one of them. Several
  /// guests can share a contact (e.g. a family phone).
  /// Asks again only when the e-mail or phone has changed since.
  /// Returns false when the question was not answered.
  Future<bool> _checkExistingGuest() async {
    final email = _email;
    final phoneNumber = _phoneNumber;
    final contactKey = '${email ?? ''}|${phoneNumber ?? ''}';
    if (contactKey == _checkedGuestContact) {
      return true;
    }

    final matchingGuests = email == null && phoneNumber == null
        ? const <Guest>[]
        : _guestRepository.findGuests(email: email, phoneNumber: phoneNumber);
    int? guestId;
    if (matchingGuests.length == 1) {
      final confirmation = await _confirmGuest(matchingGuests.single);
      if (!mounted || confirmation == null) {
        return false;
      }
      guestId = confirmation ? matchingGuests.single.id : null;
    } else if (matchingGuests.length > 1) {
      final choice = await _chooseGuest(matchingGuests);
      if (!mounted || choice == null) {
        return false;
      }
      guestId = choice.guestId;
    }
    _existingGuestId = guestId;
    _checkedGuestContact = contactKey;
    return true;
  }

  void _goBack() {
    if (_stage == 0 || _isSubmitting) {
      return;
    }
    setState(() {
      _stage--;
    });
  }

  Future<void> _submitReservation() async {
    if (_isSubmitting || !_validateCurrentStage()) {
      return;
    }

    final reservedRooms = <Room, BedConfigurations>{
      for (final room in widget.selectedRooms)
        room: _selectedConfigurations[room.id]!,
    };
    final extraBeds = <Room, bool>{
      for (final room in widget.selectedRooms)
        room: _selectedExtraBeds[room.id] ?? false,
    };
    final totalGrosze = _calculateTotalGrosze();
    if (totalGrosze == null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });
    try {
      final email = _email;
      final phoneNumber = _phoneNumber;
      // Decided right after the guest data step (see _checkExistingGuest).
      final guestId = _existingGuestId;

      // addReservation checks again that the rooms are still free and
      // throws RoomsTakenException if not (handled below).
      final guestName = _firstNameController.text.trim();
      final guestSurname = _lastNameController.text.trim();
      final reservationId = _reservationRepository.addReservation(
        totalGrosze: totalGrosze,
        reservedRooms: reservedRooms,
        extraBeds: extraBeds,
        guestName: guestName,
        guestSurname: guestSurname,
        email: email,
        phoneNumber: phoneNumber,
        guestId: guestId,
        guestCount: widget.numberOfGuests,
        checkInDate: widget.checkIn,
        checkOutDate: widget.checkOut,
      );

      // The reservation is saved; the e-mail is extra. A failed e-mail never
      // undoes the reservation, it only shows a note.
      _ConfirmationEmailResult? emailResult;
      if (email != null) {
        emailResult = await _sendConfirmationEmail(
          Reservation(
            id: reservationId,
            reservedRooms: widget.selectedRooms,
            bedConfigurations: {
              for (final entry in reservedRooms.entries)
                entry.key.id: entry.value,
            },
            extraBeds: {
              for (final entry in extraBeds.entries) entry.key.id: entry.value,
            },
            guestName: guestName,
            guestSurname: guestSurname,
            email: email,
            phoneNumber: phoneNumber,
            guestCount: widget.numberOfGuests,
            checkInDate: widget.checkIn,
            checkOutDate: widget.checkOut,
            totalGrosze: totalGrosze,
          ),
        );
      }
      if (!mounted) {
        return;
      }
      await _showSuccessDialog(reservationId, emailResult);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on RoomsTakenException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(roomsTakenMessage(error.roomNumbers))),
      );
    } on ArgumentError catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            polishErrorMessage(
              error,
              fallback: 'Nieprawidłowe dane rezerwacji.',
            ),
          ),
        ),
      );
    } on SqliteException catch (error) {
      debugPrint('Could not save reservation: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się zapisać rezerwacji. Spróbuj ponownie.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<_ConfirmationEmailResult> _sendConfirmationEmail(
    Reservation reservation,
  ) async {
    final message = ReservationConfirmationEmail.build(reservation);
    try {
      final delivery = await _emailSender.send(message);
      return _ConfirmationEmailResult(message: message, delivery: delivery);
    } catch (error) {
      debugPrint('Could not send confirmation e-mail: $error');
      return _ConfirmationEmailResult(
        message: message,
        errorText: error is EmailSendException ? error.message : null,
      );
    }
  }

  Future<void> _showSuccessDialog(
    int reservationId,
    _ConfirmationEmailResult? emailResult,
  ) {
    final delivery = emailResult?.delivery;
    final String? emailNote;
    if (emailResult == null) {
      emailNote = null;
    } else if (delivery == null) {
      emailNote =
          'Nie udało się wysłać potwierdzenia e-mail na adres '
          '${emailResult.message.to}. Rezerwacja jest zapisana.'
          '${emailResult.errorText == null ? '' : '\n${emailResult.errorText}'}';
    } else if (delivery.preview) {
      emailNote =
          'Tryb testowy: potwierdzenie e-mail nie zostało wysłane, '
          'zapisano tylko jego podgląd.';
    } else {
      emailNote = 'Potwierdzenie wysłano na adres ${emailResult.message.to}.';
    }

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sukces'),
        content: Text(
          'Rezerwacja nr $reservationId została pomyślnie dodana.'
          '${emailNote == null ? '' : '\n\n$emailNote'}',
        ),
        actions: [
          if (emailResult != null && delivery != null)
            TextButton.icon(
              onPressed: () => showEmailPreviewDialog(
                dialogContext,
                message: emailResult.message,
                preview: delivery.preview,
                savedPath: delivery.savedPath,
              ),
              icon: const Icon(Icons.mail_outline_rounded),
              label: const Text('Pokaż e-mail'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmGuest(Guest guest) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Znaleziono istniejącego gościa w bazie'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Czy to ten sam gość?'),
            const SizedBox(height: 12),
            Text('${guest.name} ${guest.surname}'),
            if (guest.email != null) Text('E-mail: ${guest.email}'),
            if (guest.phoneNumber != null)
              Text('Telefon: ${guest.phoneNumber}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nie, dodaj nowego gościa'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Tak'),
          ),
        ],
      ),
    );
    return confirmed;
  }

  /// Several guests share the typed e-mail or phone: lets the user pick
  /// one of them or add a new guest. Null when nothing was chosen.
  Future<_GuestChoice?> _chooseGuest(List<Guest> guests) {
    return showDialog<_GuestChoice>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Znaleziono kilku gości z tym kontaktem'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Ten adres e-mail lub numer telefonu ma kilku gości. '
                  'Wybierz, dla kogo jest rezerwacja, albo dodaj nowego gościa.',
                ),
                for (final guest in guests) ...[
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(_GuestChoice(guest.id)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${guest.name} ${guest.surname}'),
                          if (guest.email != null)
                            Text('E-mail: ${guest.email}'),
                          if (guest.phoneNumber != null)
                            Text('Telefon: ${guest.phoneNumber}'),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(const _GuestChoice(null)),
            child: const Text('Nie, dodaj nowego gościa'),
          ),
        ],
      ),
    );
  }

  String _stageTitle() {
    return switch (_stage) {
      0 => 'Dane gościa',
      1 => 'Konfiguracja pokoi',
      _ => 'Ceny i potwierdzenie',
    };
  }

  Widget _stageContent() {
    return switch (_stage) {
      0 => ReservationGuestStage(
        firstNameController: _firstNameController,
        lastNameController: _lastNameController,
        emailController: _emailController,
        phoneController: _phoneController,
        checkIn: widget.checkIn,
        checkOut: widget.checkOut,
        numberOfGuests: widget.numberOfGuests,
      ),
      1 => ReservationRoomStage(
        rooms: widget.selectedRooms,
        selectedConfigurations: _selectedConfigurations,
        selectedExtraBeds: _selectedExtraBeds,
        numberOfGuests: widget.numberOfGuests,
        onConfigurationChanged: (room, configuration) {
          setState(() {
            if (configuration == null) {
              _selectedConfigurations.remove(room.id);
            } else {
              _selectedConfigurations[room.id] = configuration;
            }
          });
        },
        onExtraBedChanged: (room, extraBed) {
          setState(() {
            _selectedExtraBeds[room.id] = extraBed;
          });
        },
      ),
      _ => ReservationPriceStage(
        rooms: widget.selectedRooms,
        roomRateControllers: _roomRateControllers,
        extraBedRateControllers: _extraBedRateControllers,
        checkIn: widget.checkIn,
        checkOut: widget.checkOut,
        guestName: _firstNameController.text.trim(),
        guestSurname: _lastNameController.text.trim(),
        numberOfGuests: widget.numberOfGuests,
        parseGrosze: _parseGrosze,
        calculateTotalGrosze: _calculateTotalGrosze,
        onPriceChanged: () => setState(() {}),
      ),
    };
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    for (final controller in _roomRateControllers.values) {
      controller.dispose();
    }
    for (final controller in _extraBedRateControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isLastStage = _stage == 2;

    return Dialog(
      insetPadding: AppSpacing.card,
      child: SizedBox(
        width: screenSize.width * 0.9,
        height: screenSize.height * 0.9,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md - 4,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: const Icon(
                      Icons.add_task_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Nowa rezerwacja - ${_stageTitle()}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  for (var index = 0; index < 3; index++)
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(
                          right: index == 2 ? 0 : AppSpacing.sm,
                        ),
                        height: 8,
                        decoration: BoxDecoration(
                          color: index <= _stage
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: AppRadius.smAll,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: Form(
                key: _stageFormKeys[_stage],
                child: SingleChildScrollView(
                  padding: AppSpacing.page,
                  child: _stageContent(),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Anuluj'),
                  ),
                  const Spacer(),
                  if (_stage > 0)
                    OutlinedButton.icon(
                      onPressed: _goBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Wstecz'),
                    ),
                  const SizedBox(width: AppSpacing.md - 4),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : isLastStage
                        ? _submitReservation
                        : _goNext,
                    icon: Icon(
                      isLastStage
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                    ),
                    label: Text(isLastStage ? 'Zarezerwuj' : 'Dalej'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The confirmation e-mail and, if it went out, how it was delivered
/// (`delivery` is null when sending failed).
class _ConfirmationEmailResult {
  const _ConfirmationEmailResult({
    required this.message,
    this.delivery,
    this.errorText,
  });

  final EmailMessage message;
  final EmailDelivery? delivery;

  /// Why sending failed, in Polish, when known.
  final String? errorText;
}

/// Tells reception which rooms were booked meanwhile and what to do.
String roomsTakenMessage(List<String> roomNumbers) {
  final rooms = roomNumbers.length == 1
      ? 'Pokój ${roomNumbers.single} jest już zajęty'
      : 'Pokoje ${roomNumbers.join(', ')} są już zajęte';
  return '$rooms w tym terminie. Rezerwacja nie została '
      'zapisana. Zamknij okno i wyszukaj wolne pokoje jeszcze raz.';
}

/// Answer to the "several guests share this contact" question.
class _GuestChoice {
  const _GuestChoice(this.guestId);

  /// The chosen existing guest, or null to add a new guest.
  final int? guestId;
}
