import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api_client.dart';
import 'core/api_config.dart';
import 'data/interntrack_repository.dart';
import 'platform/flutter_stores.dart';
import 'state/applications_controller.dart';
import 'state/auth_controller.dart';
import 'state/jobs_controller.dart';
import 'ui/home_page.dart';
import 'ui/login_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final api = ApiClient(baseUrl: apiBaseUrl);
  final repo = InternTrackRepository(
    api: api,
    tokens: SecureTokenStore(),
    store: PrefsKeyValueStore(),
  );

  final authController = AuthController(repo)..restore();
  api.onUnauthorized = authController.handleUnauthorized;

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: repo),
        ChangeNotifierProvider.value(value: authController),
        ChangeNotifierProvider(create: (_) => JobsController(repo)),
        ChangeNotifierProvider(create: (_) => ApplicationsController(repo)),
      ],
      child: const InternTrackApp(),
    ),
  );
}

class InternTrackApp extends StatelessWidget {
  const InternTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InternTrack',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    if (auth.restoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return auth.loggedIn ? const HomePage() : const LoginPage();
  }
}
