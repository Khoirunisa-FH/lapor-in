import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';

class FacilityListPage extends StatefulWidget {
  final ValueChanged<String>? onReportFacility;

  const FacilityListPage({super.key, this.onReportFacility});

  @override
  State<FacilityListPage> createState() => FacilityListPageState();
}

class FacilityListPageState extends State<FacilityListPage> {
  final LaporInRepository _repository = LaporInRepository();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _facilities = [];
  bool _isLoading = true;
  String? _error;
  DateTime? _lastSyncTime;
  String _filterMode = 'Semua';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    loadFacilities();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadFacilities({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = _facilities.isEmpty || forceRefresh;
      _error = null;
    });

    try {
      final data = await _repository.getFacilities(forceRefresh: forceRefresh);
      final syncTime = await _repository.getLastSyncTime('facilities');
      if (!mounted) return;
      setState(() {
        _facilities = data;
        _lastSyncTime = syncTime ?? DateTime.now();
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

  List<Map<String, dynamic>> get _filteredFacilities {
    final query = _searchQuery.trim().toLowerCase();
    return _facilities
        .whereType<Map<String, dynamic>>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((item) {
          final isVital = item['is_vital'] == true;
          if (_filterMode == 'Vital' && !isVital) return false;
          if (_filterMode == 'Umum' && isVital) return false;

          if (query.isEmpty) return true;
          final name = (item['name']?.toString() ?? '').toLowerCase();
          final code = (item['code']?.toString() ?? '').toLowerCase();
          final location = (item['location']?.toString() ?? '').toLowerCase();
          return name.contains(query) ||
              code.contains(query) ||
              location.contains(query);
        })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredFacilities;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Katalog Fasilitas Kampus',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            letterSpacing: -0.3,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih ruangan atau gedung untuk melapor lebih cepat',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync_rounded,
                          size: 12.5,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          AppFormatters.formatShortSyncTime(_lastSyncTime),
                          style: AppTheme.tabularNumber.copyWith(
                            fontSize: 10.5,
                            color: AppColors.inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Cari gedung, ruang, atau kode (mis. GD-A-204)...',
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
                  children: ['Semua', 'Vital', 'Umum'].map((mode) {
                    final selected = _filterMode == mode;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(mode),
                        selected: selected,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filterMode = mode),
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
              ? const FacilityListSkeleton()
              : _error != null && _facilities.isEmpty
              ? ErrorStateBox(
                  message: _error!,
                  onRetry: () => loadFacilities(forceRefresh: true),
                )
              : filtered.isEmpty
              ? EmptyStateBox(
                  icon: Icons.apartment_outlined,
                  title: _searchQuery.isNotEmpty || _filterMode != 'Semua'
                      ? 'Fasilitas tidak ditemukan'
                      : 'Belum ada data fasilitas',
                  subtitle: _searchQuery.isNotEmpty || _filterMode != 'Semua'
                      ? 'Coba ubah kata kunci pencarian atau filter kategori fasilitas.'
                      : 'Tarik layar ke bawah untuk memuat ulang daftar fasilitas kampus.',
                  actionLabel: _searchQuery.isNotEmpty || _filterMode != 'Semua'
                      ? 'Reset Filter'
                      : 'Muat Ulang',
                  onAction: () {
                    if (_searchQuery.isNotEmpty || _filterMode != 'Semua') {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _filterMode = 'Semua';
                      });
                    } else {
                      loadFacilities(forceRefresh: true);
                    }
                  },
                )
              : RefreshIndicator(
                  onRefresh: () => loadFacilities(forceRefresh: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final id = item['id']?.toString() ?? '-';
                      final code = item['code']?.toString() ?? 'FAC-$id';
                      final name =
                          item['name']?.toString() ??
                          item['nama_fasilitas']?.toString() ??
                          'Fasilitas #$id';
                      final location =
                          item['location']?.toString() ??
                          item['lokasi']?.toString() ??
                          '';
                      final isVital = item['is_vital'] == true;

                      return Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                          boxShadow: AppShadows.cardSoft,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: isVital
                                    ? AppColors.coralSoft
                                    : AppColors.cobaltSoft,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isVital
                                      ? AppColors.coralBorder
                                      : AppColors.cobaltBorder,
                                ),
                              ),
                              child: Icon(
                                isVital
                                    ? Icons.bolt_rounded
                                    : Icons.meeting_room_outlined,
                                color: isVital
                                    ? AppColors.coral
                                    : AppColors.cobalt,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7.5,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.bgWarm,
                                          borderRadius: BorderRadius.circular(
                                            7,
                                          ),
                                        ),
                                        child: Text(
                                          code,
                                          style: AppTheme.monoStyle.copyWith(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.inkSecondary,
                                          ),
                                        ),
                                      ),
                                      if (isVital)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7.5,
                                            vertical: 2.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.coralSoft,
                                            borderRadius: BorderRadius.circular(
                                              7,
                                            ),
                                            border: Border.all(
                                              color: AppColors.coralBorder,
                                            ),
                                          ),
                                          child: const Text(
                                            'VITAL',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                              color: AppColors.coral,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                      height: 1.25,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (location.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      location,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (widget.onReportFacility != null)
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => widget.onReportFacility!(id),
                                child: const Text(
                                  'Lapor',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
