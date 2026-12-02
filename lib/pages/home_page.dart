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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Keluar Akun',
          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
        ),
        content: const Text(
          'Yakin ingin logout dari sesi aplikasi LAPOR-IN?',
          style: TextStyle(color: AppColors.inkSecondary),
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
            child: const Text('Logout'),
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

  @override
  Widget build(BuildContext context) {
    final userName = _profile?.name ?? 'Mahasiswa';
    final userIdentifier = _profile?.nimNip ?? '';

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.campaign_rounded,
                color: AppColors.lime,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LAPOR-IN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    userIdentifier.isNotEmpty
                        ? '$userName • $userIdentifier'
                        : userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
            onPressed: () {
              if (_selectedIndex == 0) {
                _facilityKey.currentState?.loadFacilities(forceRefresh: true);
              } else {
                _historyKey.currentState?.loadComplaints(forceRefresh: true);
              }
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Logout',
              onPressed: _isLoggingOut ? null : _handleLogout,
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, color: AppColors.ink),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateComplaint(),
        backgroundColor: AppColors.cobalt,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Buat Pengaduan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          height: 66,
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
              icon: Icon(Icons.receipt_long_outlined, color: AppColors.inkMuted),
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
