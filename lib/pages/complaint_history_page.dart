import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'complaint_detail_page.dart';

class ComplaintHistoryPage extends StatefulWidget {
  final VoidCallback? onCreatePressed;
  final Widget? sliverAppBar;

  const ComplaintHistoryPage({
    super.key,
    this.onCreatePressed,
    this.sliverAppBar,
  });

  @override
  State<ComplaintHistoryPage> createState() => ComplaintHistoryPageState();
}

class ComplaintHistoryPageState extends State<ComplaintHistoryPage> {
  final LaporInRepository _repository = LaporInRepository();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _complaints = [];
  bool _isLoading = true;
  bool _isSyncingQueue = false;
  int _pendingQueueCount = 0;
  String? _error;
  DateTime? _lastSyncTime;
  String _selectedStatus = 'Semua';
  String _searchQuery = '';

  static const List<String> _statusFilters = [
    'Semua',
    'Menunggu',
    'Diproses',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    loadComplaints();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadComplaints({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = _complaints.isEmpty || forceRefresh;
      _error = null;
    });

    final pending = await _repository.getPendingComplaints();
    final cachedTime = await _repository.getLastSyncTime('my_complaints');
    if (mounted) {
      setState(() {
        _pendingQueueCount = pending.length;
        _lastSyncTime = cachedTime;
      });
    }

    try {
      final data = await _repository.getMyComplaints(
        forceRefresh: forceRefresh,
      );
      final updatedTime = await _repository.getLastSyncTime('my_complaints');
      if (!mounted) return;
      setState(() {
        _complaints = data;
        _lastSyncTime = updatedTime ?? DateTime.now();
        _error = null;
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

  Future<void> _syncQueue() async {
    if (_isSyncingQueue) return;
    setState(() => _isSyncingQueue = true);
    try {
      final result = await _repository.syncPending();
      if (!mounted) return;
      if (result.syncedCount > 0) {
        AppSnackbar.show(
          context,
          '${result.syncedCount} pengaduan offline berhasil dikirim.',
          isSuccess: true,
        );
      } else if (result.errors.isNotEmpty) {
        AppSnackbar.show(context, result.errors.first, isError: true);
      }
      await loadComplaints(forceRefresh: true);
    } finally {
      if (mounted) setState(() => _isSyncingQueue = false);
    }
  }

  List<Map<String, dynamic>> get _allItems => _complaints
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get _filteredItems {
    final query = _searchQuery.trim().toLowerCase();
    return _allItems.where((item) {
      if (_selectedStatus != 'Semua' &&
          AppFormatters.normalizeStatus(item['status']?.toString()) !=
              _selectedStatus) {
        return false;
      }
      if (query.isEmpty) return true;
      final title = (item['title']?.toString() ?? '').toLowerCase();
      final ticket = (item['ticket_code']?.toString() ?? '').toLowerCase();
      final category = (item['category']?.toString() ?? '').toLowerCase();
      return title.contains(query) ||
          ticket.contains(query) ||
          category.contains(query);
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

  @override
  Widget build(BuildContext context) {
    final all = _allItems;
    final filtered = _filteredItems;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => loadComplaints(forceRefresh: true),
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
                              'Riwayat Laporan',
                              style: AppTypography.pageTitle,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pantau progres dan tindak lanjut aduan Anda',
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
                        child: Text(
                          AppFormatters.formatShortSyncTime(_lastSyncTime),
                          style: AppTypography.tabular.copyWith(
                            fontSize: 11,
                            color: AppColors.inkSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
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
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Cari kode tiket, judul, atau kategori...',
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
                  if (_pendingQueueCount > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.pendingBg,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        border: Border.all(color: AppColors.pendingBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_upload_outlined,
                            size: 18,
                            color: AppColors.pendingText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '$_pendingQueueCount laporan menunggu sinkronisasi.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.pendingText,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _isSyncingQueue ? null : _syncQueue,
                            child: _isSyncingQueue
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Kirim'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_error != null && _complaints.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.pendingBg,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        border: Border.all(color: AppColors.pendingBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppColors.pendingText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Menampilkan riwayat tersimpan (${AppFormatters.formatShortSyncTime(_lastSyncTime)}).',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.pendingText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverToBoxAdapter(child: ComplaintListSkeleton())
          else if (_error != null && _complaints.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: ErrorStateBox(
                  message: _error!,
                  onRetry: () => loadComplaints(forceRefresh: true),
                ),
              ),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 96),
                child: EmptyStateBox(
                  icon: Icons.receipt_long_outlined,
                  title: _selectedStatus == 'Semua' && _searchQuery.isEmpty
                      ? 'Belum ada pengaduan'
                      : 'Tidak ada laporan ditemukan',
                  subtitle: _selectedStatus == 'Semua' && _searchQuery.isEmpty
                      ? 'Temukan fasilitas rusak atau kendala di kampus dan kirim laporan pertamamu.'
                      : 'Coba ubah filter status atau kata kunci pencarian.',
                  actionLabel:
                      _selectedStatus == 'Semua' && _searchQuery.isEmpty
                      ? 'Buat Pengaduan'
                      : 'Reset Filter',
                  onAction: _selectedStatus == 'Semua' && _searchQuery.isEmpty
                      ? widget.onCreatePressed
                      : () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _selectedStatus = 'Semua';
                          });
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
                  final id = item['id']?.toString() ?? '';
                  return StaggeredEntrance(
                    index: index,
                    child: ComplaintTicketCard(
                      complaint: item,
                      onTap: () async {
                        if (id.isEmpty) return;
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ComplaintDetailPage(
                              complaintId: id,
                              initialData: item,
                            ),
                          ),
                        );
                        if (mounted) {
                          loadComplaints(forceRefresh: true);
                        }
                      },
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
