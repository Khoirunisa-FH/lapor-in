import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'complaint_detail_page.dart';
import 'login_page.dart';

class SarprasHomePage extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const SarprasHomePage({super.key, this.onLogout});

  @override
  State<SarprasHomePage> createState() => _SarprasHomePageState();
}

class _SarprasHomePageState extends State<SarprasHomePage> {
  final LaporInRepository _repository = LaporInRepository();
  final TextEditingController _searchController = TextEditingController();

  int _selectedTab = 0;
  UserProfile? _profile;

  List<dynamic> _complaints = [];
  bool _isLoading = true;
  bool _isLoggingOut = false;
  String? _error;
  String _selectedStatus = 'Semua';
  String _searchQuery = '';

  int _reportMonth = DateTime.now().month;
  int _reportYear = DateTime.now().year;
  bool _loadingReport = false;
  Map<String, dynamic>? _reportData;
  String? _reportError;
  int? _reportStatusCode;

  static const List<String> _statusFilters = [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadAllComplaints();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final profile = await _repository.getUserProfile();
    if (!mounted) return;
    setState(() => _profile = profile);
  }

  Future<void> _loadAllComplaints({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = _complaints.isEmpty || forceRefresh;
      _error = null;
    });

    try {
      final data = await _repository.getAllComplaints(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _complaints = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMonthlyReport() async {
    setState(() {
      _loadingReport = true;
      _reportError = null;
      _reportStatusCode = null;
    });

    try {
      final data = await _repository.getMonthlyReport(
        month: _reportMonth,
        year: _reportYear,
      );
      if (!mounted) return;
      setState(() {
        _reportData = data;
        _loadingReport = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _reportError = e.message;
        _reportStatusCode = e.statusCode;
        _loadingReport = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reportError = e.toString();
        _loadingReport = false;
      });
    }
  }

  List<Map<String, dynamic>> get _allItems => _complaints
      .whereType<Map<String, dynamic>>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get _filteredItems {
    final query = _searchQuery.trim().toLowerCase();
    return _allItems.where((item) {
      final normalized = AppFormatters.normalizeStatus(
        item['status']?.toString(),
      );
      if (_selectedStatus != 'Semua' && normalized != _selectedStatus) {
        return false;
      }
      if (query.isEmpty) return true;

      final title = (item['title']?.toString() ?? '').toLowerCase();
      final ticket = (item['ticket_code']?.toString() ?? '').toLowerCase();
      final category = (item['category']?.toString() ?? '').toLowerCase();
      final facility = item['facility'] is Map
          ? ((item['facility'] as Map)['name']?.toString() ?? '').toLowerCase()
          : '';
      final reporter = item['user'] is Map
          ? ((item['user'] as Map)['name']?.toString() ?? '').toLowerCase()
          : '';

      return title.contains(query) ||
          ticket.contains(query) ||
          category.contains(query) ||
          facility.contains(query) ||
          reporter.contains(query);
    }).toList();
  }

  int _countByStatus(String status) {
    return _allItems
        .where(
          (item) =>
              AppFormatters.normalizeStatus(item['status']?.toString()) ==
              status,
        )
        .length;
  }

  Future<void> _openUpdateStatusSheet(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;

    String selectedStatus = AppFormatters.normalizeStatus(
      item['status']?.toString(),
    );
    if (!['Menunggu', 'Diproses', 'Selesai'].contains(selectedStatus)) {
      selectedStatus = 'Menunggu';
    }
    final notesController = TextEditingController();

    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Tindak Lanjut Pengaduan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item['ticket_code'] ?? '#$id'} • ${item['title'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Status Baru',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Menunggu', 'Diproses', 'Selesai'].map((status) {
                      final isSelected = selectedStatus == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        showCheckmark: false,
                        onSelected: (_) {
                          setSheetState(() => selectedStatus = status);
                        },
                        selectedColor: AppColors.obsidian,
                        backgroundColor: AppColors.bgWarm,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                        side: BorderSide(
                          color: isSelected
                              ? AppColors.obsidian
                              : AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Sarpras (Opsional)',
                      hintText:
                          'Contoh: Perbaikan selesai dilakukan oleh teknisi.',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.cobalt,
                          ),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Simpan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      try {
        await _repository.updateComplaintStatus(
          complaintId: id,
          status: selectedStatus,
          notes: notesController.text,
        );
        if (!mounted) return;
        AppSnackbar.show(
          context,
          'Status tiket diperbarui menjadi $selectedStatus.',
          isSuccess: true,
        );
        await _loadAllComplaints(forceRefresh: true);
      } catch (e) {
        if (!mounted) return;
        AppSnackbar.show(context, e.toString(), isError: true);
      }
    }

    notesController.dispose();
  }

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Keluar Akun Sarpras',
          style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        content: const Text(
          'Yakin ingin keluar dari panel Sarpras?',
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
        if (mounted) setState(() => _isLoggingOut = false);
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
    final officerName = _profile?.name ?? 'Petugas Sarpras';
    final officerId = _profile?.nimNip ?? 'SARPRAS';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        toolbarHeight: 74,
        backgroundColor: AppColors.bg,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.engineering_rounded,
                color: AppColors.lime,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LAPOR-IN • Sarpras',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    '$officerName • $officerId',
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
                if (_selectedTab == 0) {
                  _loadAllComplaints(forceRefresh: true);
                } else {
                  _loadMonthlyReport();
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
        index: _selectedTab,
        children: [_buildTicketsTab(), _buildMonthlyReportTab()],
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
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) {
            setState(() => _selectedTab = index);
            if (index == 1 && _reportData == null && !_loadingReport) {
              _loadMonthlyReport();
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.inbox_outlined, color: AppColors.inkMuted),
              selectedIcon: Icon(Icons.inbox_rounded, color: AppColors.cobalt),
              label: 'Tiket Masuk',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined, color: AppColors.inkMuted),
              selectedIcon: Icon(
                Icons.bar_chart_rounded,
                color: AppColors.cobalt,
              ),
              label: 'Laporan Bulanan',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketsTab() {
    final all = _allItems;
    final filtered = _filteredItems;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _statTile('Total', all.length, AppColors.ink),
                  const SizedBox(width: 8),
                  _statTile(
                    'Menunggu',
                    _countByStatus('Menunggu'),
                    AppColors.amberText,
                  ),
                  const SizedBox(width: 8),
                  _statTile(
                    'Diproses',
                    _countByStatus('Diproses'),
                    AppColors.cobalt,
                  ),
                  const SizedBox(width: 8),
                  _statTile(
                    'Selesai',
                    _countByStatus('Selesai'),
                    AppColors.emeraldText,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Cari kode tiket, judul, lokasi, atau pelapor...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.inkMuted,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusFilters.map((status) {
                    final selected = _selectedStatus == status;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(status),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) =>
                            setState(() => _selectedStatus = status),
                        selectedColor: AppColors.obsidian,
                        backgroundColor: AppColors.surface,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                        side: BorderSide(
                          color: selected
                              ? AppColors.obsidian
                              : AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const ComplaintListSkeleton()
              : _error != null && _complaints.isEmpty
              ? ErrorStateBox(
                  message: _error!,
                  onRetry: () => _loadAllComplaints(forceRefresh: true),
                )
              : filtered.isEmpty
              ? EmptyStateBox(
                  icon: Icons.inbox_outlined,
                  title: _searchQuery.isNotEmpty || _selectedStatus != 'Semua'
                      ? 'Tiket tidak ditemukan'
                      : 'Belum ada pengaduan masuk',
                  subtitle:
                      _searchQuery.isNotEmpty || _selectedStatus != 'Semua'
                      ? 'Coba ubah filter status atau kata kunci pencarian.'
                      : 'Semua pengaduan mahasiswa akan tampil di panel ini.',
                  actionLabel:
                      _searchQuery.isNotEmpty || _selectedStatus != 'Semua'
                      ? 'Reset Filter'
                      : 'Muat Ulang',
                  onAction: () {
                    if (_searchQuery.isNotEmpty || _selectedStatus != 'Semua') {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedStatus = 'Semua';
                      });
                    } else {
                      _loadAllComplaints(forceRefresh: true);
                    }
                  },
                )
              : RefreshIndicator(
                  onRefresh: () => _loadAllComplaints(forceRefresh: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final id = item['id']?.toString() ?? '';
                      return ComplaintCard(
                        complaint: item,
                        showReporter: true,
                        onTap: () async {
                          if (id.isEmpty) return;
                          final updated = await Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => ComplaintDetailPage(
                                    complaintId: id,
                                    initialData: item,
                                    isSarpras: true,
                                  ),
                                ),
                              );
                          if (updated == true && mounted) {
                            _loadAllComplaints(forceRefresh: true);
                          }
                        },
                        trailingAction: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            foregroundColor: AppColors.cobalt,
                            backgroundColor: AppColors.cobaltSoft,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          onPressed: () => _openUpdateStatusSheet(item),
                          icon: const Icon(Icons.edit_note_rounded, size: 16),
                          label: const Text(
                            'Ubah Status',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMonthlyReportTab() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final currentYear = DateTime.now().year;
    final years = [currentYear - 1, currentYear, currentYear + 1];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        const Text(
          'Laporan Bulanan Sarpras',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Rekapitulasi tiket pengaduan per periode bulan & tahun',
          style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.cardSoft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<int>(
                      initialValue: _reportMonth,
                      decoration: const InputDecoration(labelText: 'Bulan'),
                      items: List.generate(
                        12,
                        (i) => DropdownMenuItem<int>(
                          value: i + 1,
                          child: Text(months[i]),
                        ),
                      ),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _reportMonth = val);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: _reportYear,
                      decoration: const InputDecoration(labelText: 'Tahun'),
                      items: years
                          .map(
                            (y) => DropdownMenuItem<int>(
                              value: y,
                              child: Text('$y'),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _reportYear = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cobalt,
                ),
                onPressed: _loadingReport ? null : _loadMonthlyReport,
                icon: const Icon(Icons.analytics_outlined, size: 18),
                label: Text(
                  _loadingReport
                      ? 'Memuat Laporan...'
                      : 'Tampilkan Rekapitulasi',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_loadingReport)
          const Column(
            children: [
              ShimmerBlock(height: 110, radius: 20),
              SizedBox(height: 12),
              ShimmerBlock(height: 140, radius: 20),
            ],
          )
        else if (_reportError != null)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _reportStatusCode == 403
                    ? AppColors.amberBorder
                    : AppColors.roseBorder,
              ),
              boxShadow: AppShadows.cardSoft,
            ),
            child: Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _reportStatusCode == 403
                        ? AppColors.amberBg
                        : AppColors.roseBg,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    _reportStatusCode == 403
                        ? Icons.lock_outline_rounded
                        : Icons.error_outline_rounded,
                    color: _reportStatusCode == 403
                        ? AppColors.amberText
                        : AppColors.roseText,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _reportStatusCode == 403
                      ? 'Akses Terbatas (${_reportStatusCode ?? 403})'
                      : 'Gagal Memuat Laporan',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _reportError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          )
        else if (_reportData != null)
          _buildReportContent(_reportData!)
        else
          const EmptyStateBox(
            icon: Icons.bar_chart_rounded,
            title: 'Siap Memuat Laporan',
            subtitle:
                'Pilih periode bulan & tahun lalu tekan Tampilkan Rekapitulasi.',
          ),
      ],
    );
  }

  Widget _buildReportContent(Map<String, dynamic> report) {
    final payload = report['data'] is Map
        ? Map<String, dynamic>.from(report['data'] as Map)
        : report;

    final entries = payload.entries
        .where((e) => e.value is! List && e.value is! Map)
        .toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Periode',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            Text(
              payload.toString(),
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.inkSecondary,
              ),
            )
          else
            ...List.generate(entries.length, (i) {
              final entry = entries[i];
              final isLast = i == entries.length - 1;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.key.replaceAll('_', ' ').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                        Text(
                          '${entry.value}',
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) const Divider(),
                ],
              );
            }),
        ],
      ),
    );
  }

  Widget _statTile(String label, int count, Color accent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.cardSoft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: AppTheme.tabularNumber.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: accent,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
