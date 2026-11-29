import 'package:flutter/material.dart';

import 'login_page.dart';

class AuthGate extends StatefulWidget {
  final Future<bool> Function() checkSession;
  final Widget homePage;

  const AuthGate({
    super.key,
    required this.checkSession,
    required this.homePage,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<bool> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.checkSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const LoginPage();
        }

        if (snapshot.data == true) {
          return widget.homePage;
        }

        return const LoginPage();
      },
    );
  }
}
