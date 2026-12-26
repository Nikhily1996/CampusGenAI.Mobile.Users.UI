import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_config.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/gatekeeper_api_client.dart';
import 'state/auth_session_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final apiClient = GatekeeperApiClient(
    baseUrl: AppConfig.apiBaseUrl,
  );
  final controller = AuthSessionController(
    apiClient: apiClient,
    preferences: prefs,
  )..loadPreferences();

  runApp(CampusGenAiUsersApp(controller: controller));
}

class CampusGenAiUsersApp extends StatelessWidget {
  const CampusGenAiUsersApp({super.key, required this.controller});

  final AuthSessionController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusGenAI',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          if (controller.isAuthenticated) {
            return HomeScreen(controller: controller);
          }
          return LoginScreen(controller: controller);
        },
      ),
    );
  }
}
