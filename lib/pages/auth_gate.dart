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
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('LAPOR-IN', style: AppTypography.pageTitle),
                  const SizedBox(height: 4),
                  const Text(
                    'Sistem Pengaduan Fasilitas Kampus',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 20),
                  const SizedBox(
                    width: 120,
                    child: ClipRRect(
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.pill),
                      ),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        backgroundColor: AppColors.border,
                        color: AppColors.primary,
                      ),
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
