import 'package:flutter/material.dart';
import 'package:hotel_app/email/email_message.dart';
import 'package:hotel_app/email/hotel_info.dart';
import 'package:hotel_app/email/smtp_email_sender.dart';
import 'package:hotel_app/email/smtp_settings.dart';
import 'package:hotel_app/email/smtp_settings_store.dart';
import 'package:hotel_app/theme/app_theme.dart';

/// Settings of the hotel mailbox that sends confirmation e-mails to guests.
class EmailSettingsPanel extends StatefulWidget {
  const EmailSettingsPanel({super.key, this.store, this.transport});

  /// Where the settings are kept. Defaults to Windows' encrypted storage.
  final SmtpSettingsStore? store;

  /// Replaces the real connection in tests.
  final SmtpTransport? transport;

  @override
  State<EmailSettingsPanel> createState() => _EmailSettingsPanelState();
}

class _EmailSettingsPanelState extends State<EmailSettingsPanel> {
  late final SmtpSettingsStore _store =
      widget.store ?? SecureSmtpSettingsStore();
  final _hostController = TextEditingController();
  final _portController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = true;
  bool _enabled = false;
  bool _sendCopyToHotel = true;
  bool _showPassword = false;
  bool _busy = false;
  SmtpSecurity _security = SmtpSecurity.ssl;

  /// Result of the last save or test, shown under the buttons.
  _Status? _status;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    SmtpSettings settings;
    try {
      settings = await _store.load();
    } catch (error) {
      debugPrint('Could not load e-mail settings: $error');
      settings = SmtpSettings.defaults;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _enabled = settings.enabled;
      _hostController.text = settings.host;
      _portController.text = '${settings.port}';
      _security = settings.security;
      _usernameController.text = settings.username;
      _passwordController.text = settings.password;
      _sendCopyToHotel = settings.sendCopyToHotel;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  SmtpSettings _formSettings() {
    return SmtpSettings(
      enabled: _enabled,
      host: _hostController.text.trim(),
      port: int.tryParse(_portController.text.trim()) ?? 0,
      security: _security,
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      sendCopyToHotel: _sendCopyToHotel,
    );
  }

  /// What is missing from the form, or null if it is complete.
  String? _missingField(SmtpSettings settings) {
    if (settings.host.isEmpty) {
      return 'Wpisz adres serwera poczty.';
    }
    if (settings.port <= 0 || settings.port > 65535) {
      return 'Wpisz poprawny numer portu (np. 465).';
    }
    if (!settings.username.contains('@')) {
      return 'Wpisz pełny adres skrzynki, np. ${HotelInfo.email}.';
    }
    if (settings.password.isEmpty) {
      return 'Wpisz hasło do skrzynki pocztowej.';
    }
    return null;
  }

  void _setSecurity(SmtpSecurity security) {
    setState(() {
      // Keep the port in step with the usual pairing unless it was changed.
      final port = _portController.text.trim();
      if (security == SmtpSecurity.ssl && port == '587') {
        _portController.text = '465';
      } else if (security == SmtpSecurity.startTls && port == '465') {
        _portController.text = '587';
      }
      _security = security;
    });
  }

  Future<void> _save() async {
    final settings = _formSettings();
    final missing = settings.enabled ? _missingField(settings) : null;
    if (missing != null) {
      setState(() => _status = _Status.error(missing));
      return;
    }
    setState(() => _busy = true);
    try {
      await _store.save(settings);
      if (!mounted) {
        return;
      }
      setState(() {
        _status = _Status.ok(
          settings.enabled
              ? 'Zapisano. Potwierdzenia rezerwacji będą wysyłane do gości.'
              : 'Zapisano. Tryb testowy: e-maile nie będą wysyłane.',
        );
      });
    } catch (error) {
      debugPrint('Could not save e-mail settings: $error');
      if (mounted) {
        setState(() {
          _status = _Status.error('Nie udało się zapisać ustawień poczty.');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _sendTest() async {
    final settings = _formSettings();
    final missing = _missingField(settings);
    if (missing != null) {
      setState(() => _status = _Status.error(missing));
      return;
    }
    setState(() {
      _busy = true;
      _status = const _Status.info('Łączenie z serwerem poczty…');
    });
    try {
      await SmtpEmailSender(
        settings.copyWith(sendCopyToHotel: false),
        transport: widget.transport,
      ).send(
        EmailMessage(
          fromName: HotelInfo.name,
          fromAddress: settings.username,
          to: settings.username,
          subject: 'Wiadomość testowa z programu HotelFlow',
          body:
              'To jest wiadomość testowa.\n\n'
              'Jeśli ją widzisz, program HotelFlow może wysyłać e-maile '
              'z tej skrzynki.',
        ),
      );
      if (mounted) {
        setState(() {
          _status = _Status.ok(
            'Wiadomość testowa została wysłana na adres '
            '${settings.username}. Sprawdź skrzynkę.',
          );
        });
      }
    } on EmailSendException catch (error) {
      debugPrint('Test e-mail failed: ${error.cause}');
      if (mounted) {
        setState(() => _status = _Status.error(error.message));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _field({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? suffix,
    String? helper,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
        enableSuggestions: !obscure,
        autocorrect: false,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          prefixIcon: Icon(icon),
          suffixIcon: suffix,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: AppSpacing.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Poczta e-mail', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Z tej skrzynki program wysyła gościom potwierdzenia rezerwacji. '
            'Hasło jest zapisane tylko na tym komputerze, w zaszyfrowanym '
            'magazynie systemu Windows.',
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _enabled,
              onChanged: _busy ? null : (v) => setState(() => _enabled = v),
              title: Text(
                'Wysyłaj e-maile do gości',
                style: textTheme.bodyLarge,
              ),
              subtitle: Text(
                _enabled ? 'Włączone – potwierdzenia trafiają do gości.' : 'Wyłączone – tryb testowy, zapisywany jest tylko podgląd.',
                style: textTheme.bodyMedium,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _field(
            label: 'Serwer poczty wychodzącej (SMTP)',
            icon: Icons.dns_outlined,
            controller: _hostController,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Szyfrowanie połączenia', style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<SmtpSecurity>(
            segments: const [
              ButtonSegment(
                value: SmtpSecurity.ssl,
                icon: Icon(Icons.lock_outline),
                label: Text('SSL/TLS (port 465)'),
              ),
              ButtonSegment(
                value: SmtpSecurity.startTls,
                icon: Icon(Icons.lock_open_outlined),
                label: Text('STARTTLS (port 587)'),
              ),
            ],
            selected: {_security},
            onSelectionChanged: _busy
                ? null
                : (selection) => _setSecurity(selection.first),
          ),
          const SizedBox(height: AppSpacing.md),
          _field(
            label: 'Port',
            icon: Icons.settings_ethernet,
            controller: _portController,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: AppSpacing.md),
          _field(
            label: 'Adres skrzynki (login)',
            icon: Icons.alternate_email,
            controller: _usernameController,
            keyboardType: TextInputType.emailAddress,
            helper: 'Z tego adresu goście dostaną wiadomości.',
          ),
          const SizedBox(height: AppSpacing.md),
          _field(
            label: 'Hasło do skrzynki',
            icon: Icons.key_outlined,
            controller: _passwordController,
            obscure: !_showPassword,
            suffix: IconButton(
              tooltip: _showPassword ? 'Ukryj hasło' : 'Pokaż hasło',
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
              onPressed: () => setState(() => _showPassword = !_showPassword),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _sendCopyToHotel,
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _sendCopyToHotel = v ?? true),
              title: Text(
                'Wysyłaj kopię każdego e-maila do skrzynki hotelu',
                style: textTheme.bodyLarge,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              ElevatedButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Zapisz ustawienia'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _sendTest,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Wyślij wiadomość testową'),
              ),
            ],
          ),
          if (_status != null) ...[
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _StatusMessage(_status!),
            ),
          ],
        ],
      ),
    );
  }
}

class _Status {
  const _Status.ok(this.text)
    : colors = AppPastels.mint,
      icon = Icons.check_circle_outline;
  const _Status.error(this.text)
    : colors = AppPastels.rose,
      icon = Icons.error_outline;
  const _Status.info(this.text)
    : colors = AppPastels.sky,
      icon = Icons.hourglass_top_rounded;

  final String text;
  final StatusColors colors;
  final IconData icon;
}

/// Wrapping message box with an icon, so the result never relies on
/// colour alone.
class _StatusMessage extends StatelessWidget {
  const _StatusMessage(this.status);

  final _Status status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: status.colors.background,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(status.icon, color: status.colors.foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              status.text,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: status.colors.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
