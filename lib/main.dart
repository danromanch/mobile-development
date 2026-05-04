import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'core/app_state.dart';
import 'data/dependencies/app_dependencies.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'services/connectivity_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDependencies.initialize();

  final session = await AppDependencies.getSession();
  var initialRoute = '/login';

  if (session != null) {
    initialRoute = '/home';
    final online = await ConnectivityService.instance.hasConnection();
    if (!online) {
      AppState.pendingWarning =
          'No internet connection. Operating in offline mode.';
    }
  }

  runApp(SmartMailboxApp(initialRoute: initialRoute));
}

class SmartMailboxApp extends StatelessWidget {
  const SmartMailboxApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Mailbox',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: initialRoute,
      routes: {
        '/login': (_) => const LoginScreen(),
        '/register': (_) => const RegisterScreen(),
        '/home': (_) => const HomeScreen(),
        '/profile': (_) => const ProfileScreen(),
      },
    );
  }
}
