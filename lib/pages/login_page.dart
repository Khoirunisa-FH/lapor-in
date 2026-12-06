import 'package:flutter/material.dart';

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

  String? _validateNimNipEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'NIM / NIP wajib diisi';
    }
    if (v.contains('@') && !_emailRegex.hasMatch(v)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }

  Widget _buildBrandMark({bool compact = false}) {
    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Container(
          width: compact ? 40 : 44,
          height: compact ? 40 : 44,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Icon(
            Icons.campaign_rounded,
            color: Colors.white,
            size: compact ? 20 : 22,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LAPOR-IN',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                letterSpacing: -0.4,
              ),
            ),
            Text(
              'Campus Facility Desk',
              style: AppTypography.mono.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditorialSidePanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildBrandMark(),
        const SizedBox(height: 32),
        const Text(
          'Laporkan kendala fasilitas kampus dalam hitungan detik.',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            letterSpacing: -0.7,
            height: 1.18,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Platform terpadu bagi civitas akademika dan tim Sarpras untuk mencatat, memprioritaskan, dan menuntaskan perbaikan ruang & infrastruktur.',
          style: TextStyle(
            fontSize: 14.5,
            height: 1.6,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 28),
        _highlightRow(
          Icons.photo_camera_outlined,
          'Bukti Foto Instan',
          'Unggah kondisi ruangan langsung dari kamera ponsel maupun browser.',
        ),
        const SizedBox(height: 14),
        _highlightRow(
          Icons.timeline_rounded,
          'Pelacakan Status Real-Time',
          'Pantau tiket dari Menunggu, Diproses, hingga Selesai secara transparan.',
        ),
        const SizedBox(height: 14),
        _highlightRow(
          Icons.apartment_rounded,
          'Terintegrasi Data Fasilitas',
          'Penandaan otomatis fasilitas vital untuk penanganan prioritas tinggi.',
        ),
      ],
    );
  }

  Widget _highlightRow(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard({required bool showCompactHeader}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCompactHeader) ...[
              _buildBrandMark(compact: true),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 20),
            ],
            const Text('Masuk ke Portal', style: AppTypography.pageTitle),
            const SizedBox(height: 6),
            const Text(
              'Gunakan akun SSO Akademik (Pelapor) atau kredensial petugas Sarpras.',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.inkSecondary,
              ),
            ),
            if (_errorBanner != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.rejectedBg,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(color: AppColors.rejectedBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.rejectedText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorBanner!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.rejectedText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            _fieldLabel('NIM / NIP'),
            TextFormField(
              controller: _nimNipController,
              enabled: !_isLoading,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
              decoration: const InputDecoration(
                hintText: 'Contoh: 2320506024 atau SRP001',
                prefixIcon: Icon(
                  Icons.badge_outlined,
                  size: 20,
                  color: AppColors.inkSecondary,
                ),
              ),
              validator: _validateNimNipEmail,
            ),
            const SizedBox(height: 16),
            _fieldLabel('Kata Sandi'),
            TextFormField(
              controller: _passwordController,
              enabled: !_isLoading,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleLogin(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
              decoration: InputDecoration(
                hintText: 'Masukkan kata sandi',
                prefixIcon: const Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: AppColors.inkSecondary,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: AppColors.inkSecondary,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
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
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: 'Masuk ke Akun',
              isLoading: _isLoading,
              onPressed: _handleLogin,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isWide = constraints.maxWidth >= 820;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 40 : 20,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isWide ? 960 : 420),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 48),
                                child: StaggeredEntrance(
                                  index: 0,
                                  child: _buildEditorialSidePanel(),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 5,
                              child: StaggeredEntrance(
                                index: 1,
                                child: _buildLoginCard(
                                  showCompactHeader: false,
                                ),
                              ),
                            ),
                          ],
                        )
                      : StaggeredEntrance(
                          index: 0,
                          child: _buildLoginCard(showCompactHeader: true),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
