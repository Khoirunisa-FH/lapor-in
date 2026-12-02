import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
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
          return Scaffold(
            backgroundColor: AppColors.bg,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.ink,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.lime,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'LAPOR-IN',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.cobalt,
                    ),
                  ),
                ],
              ),
            ),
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
