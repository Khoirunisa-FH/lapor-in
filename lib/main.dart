import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/ui_state_provider.dart';
import 'pages/auth_gate.dart';
import 'pages/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Future<bool> _checkSession() async {
    // Sementara belum terhubung ke penyimpanan token.
    // Nanti diganti dengan pemeriksaan sesi sebenarnya.
    await Future.delayed(const Duration(milliseconds: 500));
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<UiStateProvider<String>>(
      create: (_) => UiStateProvider<String>(),
      child: MaterialApp(
        title: 'LAPOR-IN',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: AuthGate(checkSession: _checkSession, homePage: const HomePage()),
      ),
    );
  }
}
