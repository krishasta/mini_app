import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/power_analyzer_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_opening_animation.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MqttPowerAnalyzerApp());
}

class MqttPowerAnalyzerApp extends StatelessWidget {
  const MqttPowerAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PowerAnalyzerProvider()..connect(),
      child: Consumer<PowerAnalyzerProvider>(
        builder: (context, provider, _) {
          return MaterialApp(
            title: 'Minnie',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: provider.themeMode,
            home: AppOpeningAnimationOverlay(
              child: provider.isLoggedIn
                  ? const MainShellScreen()
                  : const LoginScreen(),
            ),
          );
        },
      ),
    );
  }
}
