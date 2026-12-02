import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repositories/lapor_in_repository.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'home_page.dart';
import 'sarpras_home_page.dart';

class LoginPage extends StatefulWidget {
  final Future<void> Function(String nimNip, String password)? onLogin;

  const LoginPage({super.key, this.onLogin});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nimNipController = TextEditingController();
  final _passwordController = TextEditingController();
  final LaporInRepository _repository = LaporInRepository();

  // Regex email yang cukup permisif (tidak terlalu ketat, cocok untuk validasi UI).
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorBanner;

  @override
  void dispose() {
    _nimNipController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorBanner = null;
    });

    try {
      final nimNip = _nimNipController.text.trim();
      final password = _passwordController.text;

      if (widget.onLogin != null) {
        await widget.onLogin!(nimNip, password);
      } else {
        await _repository.login(nimNip: nimNip, password: password);
        final role = (await _repository.getRole())?.toLowerCase() ?? '';
        if (!mounted) return;
        final target = (role.contains('sarpras') || role.contains('admin'))
            ? const SarprasHomePage()
            : const HomePage();
        // rootNavigator: true agar penggantian halaman tidak tersangkut
        // di nested navigator (mis. dari dialog/snackbar).
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushReplacement(MaterialPageRoute(builder: (_) => target));
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorBanner = e.message);
      AppSnackbar.show(context, e.message, isError: true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() => _errorBanner = msg);
      AppSnackbar.show(context, msg, isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          letterSpacing: -0.1,
        ),
      ),
    );
  }

  /// Validasi NIM / NIP / Email.
  /// - Tidak boleh kosong.
  /// - Jika mengandung '@', divalidasi sebagai email.
  String? _validateNimNipEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'NIM / NIP / Email wajib diisi';
    }
    if (v.contains('@') && !_emailRegex.hasMatch(v)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 410),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 30, 24, 26),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.cardSoft,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.obsidian,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            color: AppColors.lime,
                            size: 25,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'LAPOR-IN',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Layanan Pengaduan\nInfrastruktur Kampus',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (_errorBanner != null) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.roseBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.roseBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.roseText,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorBanner!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.roseText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      _fieldLabel('NIM / NIP / Email'),
                      AutofillGroup(
                        child: TextFormField(
                          controller: _nimNipController,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [
                            AutofillHints.username,
                            AutofillHints.email,
                          ],
                          textCapitalization: TextCapitalization.none,
                          cursorColor: AppColors.obsidian,
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                          decoration: const InputDecoration(
                            hintText: '2320506024 atau nama@gmail.com',
                            prefixIcon: Icon(
                              Icons.badge_outlined,
                              size: 20,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          validator: _validateNimNipEmail,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _fieldLabel('Kata Sandi'),
                      AutofillGroup(
                        child: TextFormField(
                          controller: _passwordController,
                          enabled: !_isLoading,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          cursorColor: AppColors.obsidian,
                          onFieldSubmitted: (_) => _handleLogin(),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Masukkan kata sandi',
                            prefixIcon: const Icon(
                              Icons.lock_outline_rounded,
                              size: 20,
                              color: AppColors.inkMuted,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppColors.inkMuted,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Kata sandi wajib diisi';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.obsidian,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Masuk ke Akun'),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 14),
                      const Text(
                        'Gunakan akun SSO Akademik Kampus',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
