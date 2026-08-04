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

/// -----------------------------------------------------------------------
/// EngiOSApp
/// -----------------------------------------------------------------------
/// Root widget for EngiOS. Wires up the single shared [SystemService]
/// instance via Provider, applies the dark engineering theme, and defines
/// the app's named route table.
/// -----------------------------------------------------------------------
class EngiOSApp extends StatelessWidget {
  const EngiOSApp({super.key});

  static const String modeSelectRoute = '/mode-select';
  static const String csDashboardRoute = '/cs-dashboard';

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SystemService>(
      create: (_) => SystemService(),
      child: MaterialApp(
        title: 'EngiOS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        initialRoute: modeSelectRoute,
        routes: {
          modeSelectRoute: (context) => const ModeSelectionScreen(),
          csDashboardRoute: (context) => const CSDashboardScreen(),
        },
      ),
    );
  }
}
