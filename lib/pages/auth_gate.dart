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
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 32,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.cardSoft,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.obsidian,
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
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Layanan Pengaduan Infrastruktur Kampus',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: AppColors.cobalt,
                      ),
                    ),
                  ],
                ),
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
