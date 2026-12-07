import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';

class FacilityListPage extends StatefulWidget {
  final ValueChanged<String>? onReportFacility;
  final Widget? sliverAppBar;

  const FacilityListPage({
    super.key,
    this.onReportFacility,
    this.sliverAppBar,
  });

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

  List<Map<String, dynamic>> get _allFacilities => _facilities
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get _filteredFacilities {
    final query = _searchQuery.trim().toLowerCase();
    return _allFacilities.where((item) {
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
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final all = _allFacilities;
    final vitalCount = all.where((e) => e['is_vital'] == true).length;
    final umumCount = all.length - vitalCount;
    final filtered = _filteredFacilities;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => loadFacilities(forceRefresh: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (widget.sliverAppBar != null) widget.sliverAppBar!,
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fasilitas Kampus',
                              style: AppTypography.pageTitle,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pilih ruangan atau gedung untuk melapor kendala',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.sync_rounded,
                              size: 13,
                              color: AppColors.inkMuted,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              AppFormatters.formatShortSyncTime(_lastSyncTime),
                              style: AppTypography.tabular.copyWith(
                                fontSize: 11,
                                color: AppColors.inkSecondary,
                                fontWeight: FontWeight.w500,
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
                      hintText:
                          'Cari gedung, ruang, atau kode (mis. GD-A-204)...',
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
                      children: [
                        AnimatedFilterPill(
                          label: 'Semua',
                          count: all.length,
                          selected: _filterMode == 'Semua',
                          onTap: () => setState(() => _filterMode = 'Semua'),
                        ),
                        const SizedBox(width: 8),
                        AnimatedFilterPill(
                          label: 'Vital',
                          count: vitalCount,
                          selected: _filterMode == 'Vital',
                          onTap: () => setState(() => _filterMode = 'Vital'),
                        ),
                        const SizedBox(width: 8),
                        AnimatedFilterPill(
                          label: 'Umum',
                          count: umumCount,
                          selected: _filterMode == 'Umum',
                          onTap: () => setState(() => _filterMode = 'Umum'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverToBoxAdapter(child: FacilityListSkeleton())
          else if (_error != null && _facilities.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: ErrorStateBox(
                  message: _error!,
                  onRetry: () => loadFacilities(forceRefresh: true),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: EmptyStateBox(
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
                  final item = filtered[index];
                  final id = item['id']?.toString() ?? '-';
                  return StaggeredEntrance(
                    index: index,
                    child: FacilityCard(
                      facility: item,
                      onReport: widget.onReportFacility != null
                          ? () => widget.onReportFacility!(id)
                          : null,
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
