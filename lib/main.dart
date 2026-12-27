import 'package:material_ui/material_ui.dart';

import 'data/database_helper.dart';
import 'screens/home_screen.dart';
import 'services/google_drive_service.dart';
import 'state/app_state.dart';
import 'state/app_state_scope.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = AppState(
    databaseHelper: DatabaseHelper(),
    cloudService: GoogleDriveBackupService(),
  );
  appState.initialize();
  runApp(DebtTrackerApp(appState: appState));
}

class DebtTrackerApp extends StatelessWidget {
  const DebtTrackerApp({
    super.key,
    required this.appState,
  });

  final AppState appState;

  ThemeData _buildTheme(Brightness brightness) {
    final seed = const Color(0xFF0F766E);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppStateScope(
      notifier: appState,
      child: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: appState.strings.appTitle,
            themeMode: appState.themeMode,
            theme: _buildTheme(Brightness.light),
            darkTheme: _buildTheme(Brightness.dark),
            locale: appState.language.materialLocale,
            supportedLocales: const [
              Locale('tr'),
              Locale('ru'),
              Locale('en'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
