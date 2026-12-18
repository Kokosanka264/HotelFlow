import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'database/database_backup.dart';
import 'database/database_helper.dart';
import 'Panels/hotel_flow_splash_screen.dart';
import 'Panels/main_frame.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HotelFlow());
}

class HotelFlow extends StatefulWidget {
  const HotelFlow({super.key});

  @override
  State<HotelFlow> createState() => _HotelFlowState();
}

class _HotelFlowState extends State<HotelFlow> {
  late final Future<void> _initialization = _initialize();

  /// Checks every hour whether today's backup is still missing, so a
  /// reception PC that is never switched off still gets a daily backup.
  Timer? _backupTimer;

  @override
  void dispose() {
    _backupTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialize() async {
    await Future.wait([
      _openDatabaseAndBackUp(),
      Future<void>.delayed(const Duration(seconds: 5)),
    ]);
  }

  /// Opens the database, then makes the daily backup while the splash
  /// screen is showing. A failed backup never stops the app; its reason is
  /// shown in Settings.
  Future<void> _openDatabaseAndBackUp() async {
    await DatabaseHelper.initialize();
    await _backUpIfDue();
    if (mounted) {
      _backupTimer = Timer.periodic(
        const Duration(hours: 1),
        (_) => _backUpIfDue(),
      );
    }
  }

  Future<void> _backUpIfDue() async {
    try {
      await DatabaseBackup().runIfDue();
    } catch (error) {
      debugPrint('Automatic backup failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // Polish for all built-in Flutter widgets (date pickers, month and day
      // names, "Anuluj"/"OK" buttons, text field context menus).
      locale: const Locale('pl'),
      supportedLocales: const [Locale('pl')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const HotelFlowSplashScreen();
          }
          if (snapshot.hasError) {
            // Technical details (often in English) go to the console only.
            debugPrint('HotelFlow startup failed: ${snapshot.error}');
            return const Scaffold(
              body: Center(
                child: Padding(
                  padding: AppSpacing.page,
                  child: Text(
                    'Nie udało się uruchomić HotelFlow.\n'
                    'Nie udało się otworzyć bazy danych. Zamknij aplikację i '
                    'uruchom ją ponownie. Jeśli problem się powtórzy, '
                    'skontaktuj się z osobą, która opiekuje się programem.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          return const MainFrame();
        },
      ),
    );
  }
}
