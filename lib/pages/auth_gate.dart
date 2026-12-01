import 'package:flutter/material.dart';

import 'login_page.dart';

class AuthGate extends StatefulWidget {
  final Future<Widget?> Function() checkSessionAndResolveHome;
  final Future<void> Function(String nimNip, String password)? onLogin;

  const AuthGate({
    super.key,
    required this.checkSessionAndResolveHome,
    this.onLogin,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<Widget?> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = widget.checkSessionAndResolveHome();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget?>(
      future: _homeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final targetHome = snapshot.data;
        if (targetHome != null) {
          return targetHome;
        }

        return LoginPage(onLogin: widget.onLogin);
      },
    );
  }
}
