import 'package:flutter/material.dart';
import 'package:hotel_app/database/calendar_date.dart';
import 'package:hotel_app/theme/app_theme.dart';

class ReservationGuestStage extends StatelessWidget {
  const ReservationGuestStage({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.emailController,
    required this.phoneController,
    required this.checkIn,
    required this.checkOut,
    required this.numberOfGuests,
  });

  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final DateTime checkIn;
  final DateTime checkOut;
  final int numberOfGuests;

  String? _requiredText(String? value, String message) {
    if (value == null || value.trim().isEmpty) {
      return message;
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Wpisz poprawny adres e-mail.';
    }
    return null;
  }

  String? _validatePhoneNumber(String? value) {
    final phone = value?.trim() ?? '';
    if (phone.isNotEmpty && !RegExp(r'^[0-9+().\-\s]{6,20}$').hasMatch(phone)) {
      return 'Wpisz poprawny numer telefonu.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: firstNameController,
                style: style,
                decoration: const InputDecoration(
                  labelText: 'Imię',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (value) => _requiredText(value, 'Wpisz imię.'),
                textCapitalization: TextCapitalization.words,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: TextFormField(
                controller: lastNameController,
                style: style,
                decoration: const InputDecoration(
                  labelText: 'Nazwisko',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => _requiredText(value, 'Wpisz nazwisko.'),
                textCapitalization: TextCapitalization.words,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: emailController,
                style: style,
                decoration: const InputDecoration(
                  labelText: 'Adres e-mail',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: _validateEmail,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: TextFormField(
                controller: phoneController,
                style: style,
                decoration: const InputDecoration(
                  labelText: 'Numer telefonu',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                keyboardType: TextInputType.phone,
                validator: _validatePhoneNumber,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _InfoField(
                label: 'Data zameldowania',
                icon: Icons.login_rounded,
                value: calendarDateText(checkIn),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _InfoField(
                label: 'Data wymeldowania',
                icon: Icons.logout_rounded,
                value: calendarDateText(checkOut),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _InfoField(
                label: 'Liczba gości',
                icon: Icons.people_alt_outlined,
                value: numberOfGuests.toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InfoField extends StatelessWidget {
  const _InfoField({
    required this.label,
    required this.icon,
    required this.value,
  });

  final String label;
  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: AppColors.surfaceMuted,
      ),
      child: Text(value, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
