import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../screens/create_complaint_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'complaint_history_page.dart';
import 'facility_list_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const HomePage({super.key, this.onLogout});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  bool _isLoggingOut = false;
  UserProfile? _profile;

  final LaporInRepository _repository = LaporInRepository();
  final GlobalKey<FacilityListPageState> _facilityKey =
      GlobalKey<FacilityListPageState>();
  final GlobalKey<ComplaintHistoryPageState> _historyKey =
      GlobalKey<ComplaintHistoryPageState>();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _repository.getUserProfile();
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  Future<void> _openCreateComplaint({String? facilityId}) async {
    final bool? created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateComplaintScreen(initialFacilityId: facilityId),
      ),
    );
    if (!mounted) return;
    if (created == true) {
      setState(() => _selectedIndex = 1);
      _historyKey.currentState?.loadComplaints(forceRefresh: true);
    }
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('Keluar Akun', style: AppTypography.sectionTitle),
        content: const Text(
          'Yakin ingin keluar dari sesi aplikasi LAPOR-IN?',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.rejectedText,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isLoggingOut = true);

    if (widget.onLogout != null) {
      try {
        await widget.onLogout!();
      } finally {
        if (mounted) {
          setState(() => _isLoggingOut = false);
        }
      }
      return;
    }

    await _repository.logout();
    if (!mounted) return;
    setState(() => _isLoggingOut = false);

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  String get _roleBadgeLabel {
    final raw = (_profile?.role ?? 'mahasiswa').trim().toLowerCase();
    if (raw.contains('dosen')) return 'DOSEN';
    if (raw.contains('tendik') || raw.contains('staff')) return 'TENDIK';
    return 'MAHASISWA';
  }

  SliverAppBar _buildSliverAppBar() {
    final userName = (_profile?.name ?? '').trim().isNotEmpty
        ? _profile!.name.trim()
        : 'Pengguna';
    final userIdentifier = (_profile?.nimNip ?? '').trim();

    return SliverAppBar(
      floating: true,
      snap: true,
      pinned: false,
      toolbarHeight: 68,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
            ),
            child: const Icon(
              Icons.campaign_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Halo, $userName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accentSky,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        _roleBadgeLabel,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                    if (userIdentifier.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          userIdentifier,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _headerActionButton(
          tooltip: 'Muat ulang',
          icon: Icons.refresh_rounded,
          onTap: () {
            if (_selectedIndex == 0) {
              _facilityKey.currentState?.loadFacilities(forceRefresh: true);
            } else {
              _historyKey.currentState?.loadComplaints(forceRefresh: true);
            }
          },
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _headerActionButton(
            tooltip: 'Keluar',
            icon: Icons.logout_rounded,
            isLoading: _isLoggingOut,
            onTap: _isLoggingOut ? null : _handleLogout,
          ),
        ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AppColors.primaryPressed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sliverAppBar = _buildSliverAppBar();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: TweenAnimationBuilder<double>(
        key: ValueKey(_selectedIndex),
        tween: Tween(begin: 0.0, end: 1.0),
        duration: AppMotion.medium,
        curve: AppMotion.easeOut,
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 8),
              child: child,
            ),
          );
        },
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            FacilityListPage(
              key: _facilityKey,
              sliverAppBar: sliverAppBar,
              onReportFacility: (facilityId) =>
                  _openCreateComplaint(facilityId: facilityId),
            ),
            ComplaintHistoryPage(
              key: _historyKey,
              sliverAppBar: sliverAppBar,
              onCreatePressed: () => _openCreateComplaint(),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTapWrapper(
        onTap: () => _openCreateComplaint(),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.accentSky,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: AppColors.accentSkyDark),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'Buat Pengaduan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            _historyKey.currentState?.loadComplaints(forceRefresh: true);
          }
        },
        items: const [
          AppBottomNavItem(
            icon: Icons.apartment_outlined,
            activeIcon: Icons.apartment_rounded,
            label: 'Fasilitas',
          ),
          AppBottomNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }

  Widget _headerActionButton({
    required String tooltip,
    required IconData icon,
    VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: ScaleTapWrapper(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, size: 19, color: Colors.white),
        ),
      ),
    );
  }
}
