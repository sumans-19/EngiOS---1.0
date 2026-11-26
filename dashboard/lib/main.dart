
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/cs_dashboard_screen.dart';
import 'screens/mode_selection_screen.dart';
import 'services/system_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EngiOSApp());
}

class EngiOSApp extends StatelessWidget {
  const EngiOSApp({super.key});

  static const String modeSelectRoute = '/mode-select';
  static const String csDashboardRoute = '/cs-dashboard';

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SystemService>(
          create: (_) => SystemService(),
        ),
        ChangeNotifierProvider<EngiOSThemeProvider>(
          create: (_) => EngiOSThemeProvider(),
        ),
      ],
      child: Consumer<EngiOSThemeProvider>(
        builder: (context, themeProvider, child) {
          final palette = themeProvider.palette;
          final appTheme = AppTheme.themeFor(palette);

          return MaterialApp(
            title: 'EngiOS',
            debugShowCheckedModeBanner: false,

            // Dynamic application theme
            theme: appTheme,
            darkTheme: appTheme,
            themeMode: palette.isLight
                ? ThemeMode.light
                : ThemeMode.dark,

            // Existing navigation
            initialRoute: modeSelectRoute,
            routes: {
              modeSelectRoute: (context) =>
                  const ModeSelectionScreen(),
              csDashboardRoute: (context) =>
                  const CSDashboardScreen(),
            },
          );
        },
      ),
    );
  }
}
