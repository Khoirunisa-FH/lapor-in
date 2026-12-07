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
  final TextEditingController _facilitySearchController =
      TextEditingController();

  int _selectedTab = 0;
  UserProfile? _profile;

  List<dynamic> _complaints = [];
  bool _isLoading = true;
  bool _isLoggingOut = false;
  bool _isResetting = false;
  String? _error;
  String _selectedStatus = 'Semua';
  String _searchQuery = '';

  List<dynamic> _facilities = [];
  bool _loadingFacilities = false;
  String? _facilitiesError;
  String _facilitySearchQuery = '';
  String _facilityFilterMode = 'Semua';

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
    _loadFacilities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _facilitySearchController.dispose();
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

  Future<void> _loadFacilities({bool forceRefresh = false}) async {
    setState(() {
      _loadingFacilities = _facilities.isEmpty || forceRefresh;
      _facilitiesError = null;
    });

    try {
      final data = await _repository.getFacilities(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _facilities = data;
        _loadingFacilities = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _facilitiesError = e.toString();
        _loadingFacilities = false;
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
      .whereType<Map>()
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

  List<Map<String, dynamic>> get _allFacilities => _facilities
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get _filteredFacilities {
    final query = _facilitySearchQuery.trim().toLowerCase();
    return _allFacilities.where((item) {
      final isVital = item['is_vital'] == true;
      if (_facilityFilterMode == 'Vital' && !isVital) return false;
      if (_facilityFilterMode == 'Umum' && isVital) return false;

      if (query.isEmpty) return true;
      final code = (item['code']?.toString() ?? '').toLowerCase();
      final name = (item['name']?.toString() ?? '').toLowerCase();
      final location = (item['location']?.toString() ?? '').toLowerCase();
      return code.contains(query) ||
          name.contains(query) ||
          location.contains(query);
    }).toList();
  }

  int _countByStatus(String status) {
    if (status == 'Semua') return _allItems.length;
    return _allItems
        .where(
          (item) =>
              AppFormatters.normalizeStatus(item['status']?.toString()) ==
              status,
        )
        .length;
  }

  Future<void> _openCreateFacilitySheet() async {
    final formKey = GlobalKey<FormState>();
    final codeController = TextEditingController();
    final nameController = TextEditingController();
    final locationController = TextEditingController();

    bool isVital = false;
    bool isSaving = false;
    String? generalError;
    Map<String, String> fieldErrors = {};

    final bool? created = await showSmoothBottomSheet<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            Future<void> submit() async {
              if (isSaving) return;
              setSheetState(() {
                generalError = null;
                fieldErrors = {};
              });
              if (!(formKey.currentState?.validate() ?? false)) return;

              setSheetState(() => isSaving = true);
              try {
                await _repository.createFacility(
                  code: codeController.text,
                  name: nameController.text,
                  location: locationController.text,
                  isVital: isVital,
                );
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop(true);
              } on ApiException catch (e) {
                if (!ctx.mounted) return;
                final parsed = <String, String>{};
                e.fieldErrors?.forEach((key, value) {
                  if (value.isNotEmpty) parsed[key] = value.first;
                });
                setSheetState(() {
                  isSaving = false;
                  fieldErrors = parsed;
                  generalError = parsed.isEmpty
                      ? e.message
                      : 'Periksa kembali isian yang ditandai merah.';
                });
              } catch (e) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  isSaving = false;
                  generalError = e.toString();
                });
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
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
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Tambah Fasilitas Baru',
                        style: AppTypography.pageTitle,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Fasilitas baru akan langsung muncul di pilihan pengaduan mahasiswa.',
                        style: AppTypography.caption,
                      ),
                      if (generalError != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.rejectedBg,
                            borderRadius: BorderRadius.circular(
                              AppRadius.control,
                            ),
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
                                  generalError!,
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
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: codeController,
                        autofocus: true,
                        enabled: !isSaving,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Kode Fasilitas',
                          hintText: 'Contoh: GD-C-301',
                          prefixIcon: const Icon(
                            Icons.qr_code_2_rounded,
                            size: 20,
                            color: AppColors.inkSecondary,
                          ),
                          errorText: fieldErrors['code'],
                        ),
                        onChanged: (_) {
                          if (fieldErrors.containsKey('code')) {
                            setSheetState(() => fieldErrors.remove('code'));
                          }
                        },
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Kode fasilitas wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: nameController,
                        enabled: !isSaving,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Nama Fasilitas / Ruangan',
                          hintText: 'Contoh: Gedung C - Ruang Kuliah 301',
                          prefixIcon: const Icon(
                            Icons.apartment_rounded,
                            size: 20,
                            color: AppColors.inkSecondary,
                          ),
                          errorText: fieldErrors['name'],
                        ),
                        onChanged: (_) {
                          if (fieldErrors.containsKey('name')) {
                            setSheetState(() => fieldErrors.remove('name'));
                          }
                        },
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Nama fasilitas wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: locationController,
                        enabled: !isSaving,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Lokasi / Gedung (Opsional)',
                          hintText: 'Contoh: Lantai 3 Sayap Barat',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            size: 20,
                            color: AppColors.inkSecondary,
                          ),
                          errorText: fieldErrors['location'],
                        ),
                        onChanged: (_) {
                          if (fieldErrors.containsKey('location')) {
                            setSheetState(() => fieldErrors.remove('location'));
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(
                            AppRadius.control,
                          ),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          activeTrackColor: AppColors.primary,
                          value: isVital,
                          onChanged: isSaving
                              ? null
                              : (val) => setSheetState(() => isVital = val),
                          title: const Text(
                            'Fasilitas Vital',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          subtitle: const Text(
                            'Pengaduan pada fasilitas vital otomatis mendapat prioritas tinggi.',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving
                                  ? null
                                  : () => Navigator.pop(ctx, false),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppPrimaryButton(
                              label: 'Simpan Fasilitas',
                              isLoading: isSaving,
                              onPressed: submit,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    codeController.dispose();
    nameController.dispose();
    locationController.dispose();

    if (created == true && mounted) {
      AppSnackbar.show(
        context,
        'Fasilitas baru berhasil ditambahkan.',
        isSuccess: true,
      );
      await _loadFacilities(forceRefresh: true);
    }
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

    final bool? saved = await showSmoothBottomSheet<bool>(
      context: context,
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
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Tindak Lanjut Pengaduan',
                    style: AppTypography.sectionTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item['ticket_code'] ?? '#$id'} • ${item['title'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pilih Status Baru',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['Menunggu', 'Diproses', 'Selesai'].map((status) {
                      return AnimatedFilterPill(
                        label: status,
                        selected: selectedStatus == status,
                        onTap: () =>
                            setSheetState(() => selectedStatus = status),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    autofocus: true,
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
                        child: AppPrimaryButton(
                          label: 'Simpan Status',
                          onPressed: () => Navigator.pop(ctx, true),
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          'Keluar Akun Sarpras',
          style: AppTypography.sectionTitle,
        ),
        content: const Text(
          'Yakin ingin logout dari panel Sarpras?',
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

  Future<void> _handleResetComplaints() async {
    if (_isResetting) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppColors.rejectedText,
              size: 22,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text('Reset Data Tiket', style: AppTypography.sectionTitle),
            ),
          ],
        ),
        content: const Text(
          'Hapus semua tiket pengaduan dan mulai dari 0? Tindakan ini tidak dapat dibatalkan.',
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
            child: const Text('Reset Tiket'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _isResetting = true);
    try {
      await _repository.resetComplaints();
      if (!mounted) return;
      setState(() {
        _complaints = [];
        _selectedStatus = 'Semua';
        _searchController.clear();
        _searchQuery = '';
      });
      AppSnackbar.show(
        context,
        'Semua tiket pengaduan berhasil dihapus.',
        isSuccess: true,
      );
      await _loadAllComplaints(forceRefresh: true);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
  }

  SliverAppBar _buildSliverAppBar() {
    final officerName = _profile?.name ?? 'Petugas Sarpras';
    final officerId = _profile?.nimNip ?? 'SARPRAS';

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
              Icons.engineering_rounded,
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
                const Text(
                  'LAPOR-IN • Sarpras',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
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
                        color: AppColors.accentAmber,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Text(
                        'PETUGAS',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                          letterSpacing: 0.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$officerName • $officerId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.82),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        _headerActionButton(
          tooltip: 'Reset Tiket',
          icon: Icons.delete_sweep_rounded,
          isLoading: _isResetting,
          isDestructive: true,
          onTap: _isResetting ? null : _handleResetComplaints,
        ),
        const SizedBox(width: 6),
        _headerActionButton(
          tooltip: 'Muat ulang',
          icon: Icons.refresh_rounded,
          onTap: () {
            if (_selectedTab == 0) {
              _loadAllComplaints(forceRefresh: true);
            } else if (_selectedTab == 1) {
              _loadFacilities(forceRefresh: true);
            } else {
              _loadMonthlyReport();
            }
          },
        ),
        const SizedBox(width: 6),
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
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: TweenAnimationBuilder<double>(
        key: ValueKey(_selectedTab),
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
          index: _selectedTab,
          children: [
            _buildTicketsTab(),
            _buildFacilitiesTab(),
            _buildMonthlyReportTab(),
          ],
        ),
      ),
      floatingActionButton: _selectedTab == 1
          ? ScaleTapWrapper(
              onTap: _openCreateFacilitySheet,
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  color: AppColors.accentGreen,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(color: AppColors.accentGreenDark),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Tambah Fasilitas',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _selectedTab,
        onTap: (index) {
          setState(() => _selectedTab = index);
          if (index == 1 && _facilities.isEmpty && !_loadingFacilities) {
            _loadFacilities();
          } else if (index == 2 && _reportData == null && !_loadingReport) {
            _loadMonthlyReport();
          }
        },
        items: const [
          AppBottomNavItem(
            icon: Icons.inbox_outlined,
            activeIcon: Icons.inbox_rounded,
            label: 'Tiket Masuk',
          ),
          AppBottomNavItem(
            icon: Icons.apartment_outlined,
            activeIcon: Icons.apartment_rounded,
            label: 'Fasilitas',
          ),
          AppBottomNavItem(
            icon: Icons.bar_chart_outlined,
            activeIcon: Icons.bar_chart_rounded,
            label: 'Laporan',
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
    bool isDestructive = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: ScaleTapWrapper(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDestructive
                ? AppColors.rejectedBorder.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDestructive
                  ? AppColors.rejectedBorder.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.22),
            ),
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

  Widget _buildTicketsTab() {
    final all = _allItems;
    final filtered = _filteredItems;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadAllComplaints(forceRefresh: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Antrean Pengaduan',
                    style: AppTypography.pageTitle,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pantau KPI tiket aktif dan perbarui progres penanganan',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      KpiMetricTile(
                        label: 'Total',
                        count: all.length,
                        dotColor: AppColors.ink,
                        isSelected: _selectedStatus == 'Semua',
                        onTap: () => setState(() => _selectedStatus = 'Semua'),
                      ),
                      const SizedBox(width: 8),
                      KpiMetricTile(
                        label: 'Menunggu',
                        count: _countByStatus('Menunggu'),
                        dotColor: AppColors.pendingText,
                        isSelected: _selectedStatus == 'Menunggu',
                        onTap: () =>
                            setState(() => _selectedStatus = 'Menunggu'),
                      ),
                      const SizedBox(width: 8),
                      KpiMetricTile(
                        label: 'Diproses',
                        count: _countByStatus('Diproses'),
                        dotColor: AppColors.progressText,
                        isSelected: _selectedStatus == 'Diproses',
                        onTap: () =>
                            setState(() => _selectedStatus = 'Diproses'),
                      ),
                      const SizedBox(width: 8),
                      KpiMetricTile(
                        label: 'Selesai',
                        count: _countByStatus('Selesai'),
                        dotColor: AppColors.resolvedText,
                        isSelected: _selectedStatus == 'Selesai',
                        onTap: () =>
                            setState(() => _selectedStatus = 'Selesai'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText:
                          'Cari kode tiket, judul, lokasi, atau pelapor...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.inkSecondary,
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
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: AnimatedFilterPill(
                            label: status,
                            count: _countByStatus(status),
                            selected: _selectedStatus == status,
                            onTap: () =>
                                setState(() => _selectedStatus = status),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverToBoxAdapter(child: ComplaintListSkeleton())
          else if (_error != null && _complaints.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 48),
                child: ErrorStateBox(
                  message: _error!,
                  onRetry: () => _loadAllComplaints(forceRefresh: true),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 48),
                child: EmptyStateBox(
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
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final id = item['id']?.toString() ?? '';
                  return StaggeredEntrance(
                    index: index,
                    child: ComplaintTicketCard(
                      complaint: item,
                      showReporter: true,
                      onTap: () async {
                        if (id.isEmpty) return;
                        final updated = await Navigator.of(context).push<bool>(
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
                      trailingAction: ScaleTapWrapper(
                        onTap: () => _openUpdateStatusSheet(item),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.primaryBorder),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.edit_note_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Ubah Status',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFacilitiesTab() {
    final all = _allFacilities;
    final vitalCount = all.where((e) => e['is_vital'] == true).length;
    final umumCount = all.length - vitalCount;
    final filtered = _filteredFacilities;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _loadFacilities(forceRefresh: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Manajemen Fasilitas',
                              style: AppTypography.pageTitle,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Kelola gedung & ruangan aktif di sistem kampus',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AppPrimaryButton(
                        label: 'Tambah',
                        icon: Icons.add_rounded,
                        fullWidth: false,
                        height: 40,
                        onPressed: _openCreateFacilitySheet,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _facilitySearchController,
                    onChanged: (value) =>
                        setState(() => _facilitySearchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'Cari kode, nama fasilitas, atau lokasi...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.inkSecondary,
                      ),
                      suffixIcon: _facilitySearchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _facilitySearchController.clear();
                                setState(() => _facilitySearchQuery = '');
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        AnimatedFilterPill(
                          label: 'Semua',
                          count: all.length,
                          selected: _facilityFilterMode == 'Semua',
                          onTap: () =>
                              setState(() => _facilityFilterMode = 'Semua'),
                        ),
                        const SizedBox(width: 8),
                        AnimatedFilterPill(
                          label: 'Vital',
                          count: vitalCount,
                          selected: _facilityFilterMode == 'Vital',
                          onTap: () =>
                              setState(() => _facilityFilterMode = 'Vital'),
                        ),
                        const SizedBox(width: 8),
                        AnimatedFilterPill(
                          label: 'Umum',
                          count: umumCount,
                          selected: _facilityFilterMode == 'Umum',
                          onTap: () =>
                              setState(() => _facilityFilterMode = 'Umum'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_loadingFacilities)
            const SliverToBoxAdapter(child: FacilityListSkeleton())
          else if (_facilitiesError != null && _facilities.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: ErrorStateBox(
                  message: _facilitiesError!,
                  onRetry: () => _loadFacilities(forceRefresh: true),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: EmptyStateBox(
                  icon: Icons.apartment_outlined,
                  title:
                      _facilitySearchQuery.isNotEmpty ||
                          _facilityFilterMode != 'Semua'
                      ? 'Fasilitas tidak ditemukan'
                      : 'Belum ada fasilitas terdaftar',
                  subtitle:
                      _facilitySearchQuery.isNotEmpty ||
                          _facilityFilterMode != 'Semua'
                      ? 'Coba ubah kata kunci pencarian atau filter kategori.'
                      : 'Tambahkan fasilitas kampus pertama agar mahasiswa bisa memilih lokasi pengaduan.',
                  actionLabel:
                      _facilitySearchQuery.isNotEmpty ||
                          _facilityFilterMode != 'Semua'
                      ? 'Reset Filter'
                      : 'Tambah Fasilitas',
                  onAction: () {
                    if (_facilitySearchQuery.isNotEmpty ||
                        _facilityFilterMode != 'Semua') {
                      _facilitySearchController.clear();
                      setState(() {
                        _facilitySearchQuery = '';
                        _facilityFilterMode = 'Semua';
                      });
                    } else {
                      _openCreateFacilitySheet();
                    }
                  },
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return StaggeredEntrance(
                    index: index,
                    child: FacilityCard(facility: filtered[index]),
                  );
                },
              ),
            ),
        ],
      ),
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

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        _buildSliverAppBar(),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text('Laporan Bulanan', style: AppTypography.pageTitle),
              const SizedBox(height: 2),
              const Text(
                'Rekapitulasi pengaduan fasilitas per periode bulan & tahun',
                style: AppTypography.caption,
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.border),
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
                            decoration: const InputDecoration(
                              labelText: 'Bulan',
                            ),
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
                            decoration: const InputDecoration(
                              labelText: 'Tahun',
                            ),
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
                    const SizedBox(height: 14),
                    AppPrimaryButton(
                      label: 'Tampilkan Rekapitulasi',
                      icon: Icons.analytics_outlined,
                      isLoading: _loadingReport,
                      onPressed: _loadMonthlyReport,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: AppMotion.medium,
                switchInCurve: AppMotion.easeOut,
                switchOutCurve: AppMotion.easeOut,
                child: _loadingReport
                    ? const ReportSkeleton(key: ValueKey('loading'))
                    : _reportError != null
                    ? Container(
                        key: const ValueKey('error'),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(
                            color: _reportStatusCode == 403
                                ? AppColors.pendingBorder
                                : AppColors.rejectedBorder,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _reportStatusCode == 403
                                    ? AppColors.pendingBg
                                    : AppColors.rejectedBg,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.control,
                                ),
                              ),
                              child: Icon(
                                _reportStatusCode == 403
                                    ? Icons.lock_outline_rounded
                                    : Icons.error_outline_rounded,
                                color: _reportStatusCode == 403
                                    ? AppColors.pendingText
                                    : AppColors.rejectedText,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _reportStatusCode == 403
                                  ? 'Akses Terbatas (${_reportStatusCode ?? 403})'
                                  : 'Gagal Memuat Laporan',
                              style: AppTypography.cardTitle,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _reportError!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.inkSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _reportData != null
                    ? _buildReportContent(_reportData!)
                    : const EmptyStateBox(
                        key: ValueKey('empty'),
                        icon: Icons.bar_chart_rounded,
                        title: 'Siap Memuat Laporan',
                        subtitle:
                            'Pilih periode bulan & tahun lalu tekan Tampilkan Rekapitulasi.',
                      ),
              ),
            ]),
          ),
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
      key: const ValueKey('content'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ringkasan Periode', style: AppTypography.sectionTitle),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            Text(payload.toString(), style: AppTypography.body)
          else
            ...entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key.replaceAll('_', ' ').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value}',
                      style: AppTypography.tabular.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
