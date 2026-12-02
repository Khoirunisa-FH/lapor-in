import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../screens/create_complaint_screen.dart';
import '../theme/app_theme.dart';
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Keluar Akun',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        content: const Text(
          'Yakin ingin keluar dari sesi aplikasi LAPOR-IN?',
          style: TextStyle(color: AppColors.inkSecondary, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.roseText,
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

  @override
  Widget build(BuildContext context) {
    final userName = (_profile?.name ?? '').trim().isNotEmpty
        ? _profile!.name!.trim()
        : 'Pengguna';
    final userIdentifier = (_profile?.nimNip ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        toolbarHeight: 74,
        backgroundColor: AppColors.bg,
        title: Row(
          children: [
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
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          _roleBadgeLabel,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ),
                      if (userIdentifier.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            userIdentifier,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.monoStyle.copyWith(
                              fontSize: 11,
                              color: AppColors.inkMuted,
                              fontWeight: FontWeight.w600,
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
          Container(
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(
                Icons.refresh_rounded,
                size: 20,
                color: AppColors.ink,
              ),
              onPressed: () {
                if (_selectedIndex == 0) {
                  _facilityKey.currentState?.loadFacilities(forceRefresh: true);
                } else {
                  _historyKey.currentState?.loadComplaints(forceRefresh: true);
                }
              },
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: IconButton(
              tooltip: 'Keluar',
              onPressed: _isLoggingOut ? null : _handleLogout,
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: AppColors.ink,
                    ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          FacilityListPage(
            key: _facilityKey,
            onReportFacility: (facilityId) =>
                _openCreateComplaint(facilityId: facilityId),
          ),
          ComplaintHistoryPage(
            key: _historyKey,
            onCreatePressed: () => _openCreateComplaint(),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppShadows.floatingAction,
        ),
        child: FloatingActionButton.extended(
          onPressed: () => _openCreateComplaint(),
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          elevation: 0,
          highlightElevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text(
            'Buat Laporan',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          height: 68,
          backgroundColor: AppColors.surface,
          elevation: 0,
          indicatorColor: AppColors.cobaltSoft,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
            if (index == 1) {
              _historyKey.currentState?.loadComplaints(forceRefresh: true);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.apartment_outlined, color: AppColors.inkMuted),
              selectedIcon: Icon(
                Icons.apartment_rounded,
                color: AppColors.cobalt,
              ),
              label: 'Fasilitas',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.receipt_long_outlined,
                color: AppColors.inkMuted,
              ),
              selectedIcon: Icon(
                Icons.receipt_long_rounded,
                color: AppColors.cobalt,
              ),
              label: 'Riwayat',
            ),
          ],
        ),
      ),
    );
  }
}
