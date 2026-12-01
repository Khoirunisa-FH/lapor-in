import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/auth_gate.dart';
import 'pages/home_page.dart';
import 'pages/sarpras_home_page.dart';
import 'providers/ui_state_provider.dart';
import 'repositories/lapor_in_repository.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final LaporInRepository _repository = LaporInRepository();

  Future<Widget> _buildHomeByRole() async {
    final role = (await _repository.getRole())?.toLowerCase() ?? '';
    if (role.contains('sarpras') || role.contains('admin')) {
      return SarprasHomePage(onLogout: _handleLogout);
    }
    return HomePage(onLogout: _handleLogout);
  }

  Future<Widget?> _checkSessionAndResolveHome() async {
    final token = await _repository.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    return _buildHomeByRole();
  }

  Future<void> _handleLogin(String nimNip, String password) async {
    await _repository.login(nimNip: nimNip, password: password);
    final targetPage = await _buildHomeByRole();
    _navigatorKey.currentState?.pushReplacement(
      MaterialPageRoute(builder: (_) => targetPage),
    );
  }

  Future<void> _handleLogout() async {
    await _repository.logout();

    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => AuthGate(
          checkSessionAndResolveHome: _checkSessionAndResolveHome,
          onLogin: _handleLogin,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<UiStateProvider<String>>(
      create: (_) => UiStateProvider<String>(),
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'LAPOR-IN',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: AuthGate(
          checkSessionAndResolveHome: _checkSessionAndResolveHome,
          onLogin: _handleLogin,
        ),
      ),
    );
  }
}
