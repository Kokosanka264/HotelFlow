import 'package:flutter/material.dart';
import 'package:hotel_app/database/guest_repository.dart';
import 'package:hotel_app/methods/contact_validators.dart';
import 'package:hotel_app/methods/error_messages.dart';
import 'package:hotel_app/models/guest.dart';
import 'package:hotel_app/theme/app_theme.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

class GuestManagePanel extends StatefulWidget {
  const GuestManagePanel({
    super.key,
    required this.guest,
    required this.guestRepository,
  });

  final Guest guest;
  final GuestRepository guestRepository;

  @override
  State<GuestManagePanel> createState() => _GuestManagePanelState();
}

class _GuestManagePanelState extends State<GuestManagePanel> {
  late final TextEditingController _nameController;
  late final TextEditingController _surnameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  late final bool _canDeleteGuest;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.guest.name);
    _surnameController = TextEditingController(text: widget.guest.surname);
    _emailController = TextEditingController(text: widget.guest.email ?? '');
    _phoneController = TextEditingController(
      text: widget.guest.phoneNumber ?? '',
    );
    _canDeleteGuest = widget.guestRepository
        .getReservationsByGuestId(widget.guest.id)
        .isEmpty;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Pole „$label” jest wymagane.';
    }
    return null;
  }

  Future<void> _saveGuest() async {
    // Shows the reason under each wrong field instead of doing nothing.
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final name = _nameController.text.trim();
    final surname = _surnameController.text.trim();

    setState(() {
      _isSaving = true;
    });
    try {
      // An emptied field removes the e-mail or phone from the guest.
      final emailText = _emailController.text.trim();
      final phoneText = _phoneController.text.trim();
      final email = emailText.isEmpty ? null : emailText;
      final phoneNumber = phoneText.isEmpty ? null : phoneText;
      final updated = widget.guestRepository.updateGuest(
        guestId: widget.guest.id,
        name: name,
        surname: surname,
        email: email,
        phoneNumber: phoneNumber,
      );
      if (!mounted) {
        return;
      }
      if (!updated) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Nie znaleziono gościa.')));
        return;
      }
      Navigator.of(context).pop(
        Guest(
          id: widget.guest.id,
          name: name,
          surname: surname,
          email: email,
          phoneNumber: phoneNumber,
        ),
      );
    } on ArgumentError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              polishErrorMessage(error, fallback: 'Nieprawidłowe dane gościa.'),
            ),
          ),
        );
      }
    } on SqliteException catch (error) {
      debugPrint('Could not update guest: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zapisać gościa. Spróbuj ponownie.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _removeGuest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: const Text('Czy na pewno chcesz usunąć tego gościa?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          ElevatedButton(
            style: AppButtonStyles.danger,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń gościa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      final removed = widget.guestRepository.removeGuestFromDb(widget.guest.id);
      if (!mounted) {
        return;
      }
      if (!removed) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Nie znaleziono gościa.')));
        return;
      }
      Navigator.of(context).pop(true);
    } on SqliteException catch (error) {
      debugPrint('Could not remove guest: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie można usunąć gościa. Spróbuj ponownie.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: AppSpacing.page,
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Zarządzaj gościem',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    tooltip: 'Zamknij',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Zmień dane gościa', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Imię',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (value) => _required(value, 'Imię'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _surnameController,
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Nazwisko',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => _required(value, 'Nazwisko'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _emailController,
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Adres e-mail',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: validateOptionalEmail,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _phoneController,
                style: textTheme.bodyLarge,
                decoration: const InputDecoration(
                  labelText: 'Numer telefonu',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                keyboardType: TextInputType.phone,
                validator: validateOptionalPhone,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Tooltip(
                    message: _canDeleteGuest
                        ? 'Usuń gościa'
                        : 'Nie można usunąć gościa z rezerwacjami',
                    child: ElevatedButton.icon(
                      style: AppButtonStyles.danger,
                      onPressed: _canDeleteGuest ? _removeGuest : null,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Usuń gościa'),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveGuest,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Zapisz'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
