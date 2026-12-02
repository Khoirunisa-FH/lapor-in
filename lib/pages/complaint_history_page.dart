import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';
import 'complaint_detail_page.dart';

class ComplaintHistoryPage extends StatefulWidget {
  final VoidCallback? onCreatePressed;

  const ComplaintHistoryPage({super.key, this.onCreatePressed});

  @override
  State<ComplaintHistoryPage> createState() => ComplaintHistoryPageState();
}

class ComplaintHistoryPageState extends State<ComplaintHistoryPage> {
  final LaporInRepository _repository = LaporInRepository();

  List<dynamic> _complaints = [];
  bool _isLoading = true;
  bool _isSyncingQueue = false;
  int _pendingQueueCount = 0;
  String? _error;
  DateTime? _lastSyncTime;
  String _selectedStatus = 'Semua';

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
      .whereType<Map<String, dynamic>>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  List<Map<String, dynamic>> get _filteredItems {
    if (_selectedStatus == 'Semua') return _allItems;
    return _allItems
        .where(
          (item) =>
              AppFormatters.normalizeStatus(item['status']?.toString()) ==
              _selectedStatus,
        )
        .toList();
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

  @override
  Widget build(BuildContext context) {
    final all = _allItems;
    final filtered = _filteredItems;
    final activeCount = _countByStatus('Menunggu') + _countByStatus('Diproses');
    final completedCount = _countByStatus('Selesai');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _heroSummaryCard(
                      value: '$activeCount',
                      label: 'Laporan Aktif',
                      accent: AppColors.cobalt,
                      badgeBg: AppColors.cobaltSoft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _heroSummaryCard(
                      value: '$completedCount',
                      label: 'Selesai',
                      accent: AppColors.emeraldText,
                      badgeBg: AppColors.emeraldBg,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text(
                    'Riwayat Pengaduan',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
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
                    child: Text(
                      AppFormatters.formatShortSyncTime(_lastSyncTime),
                      style: AppTheme.tabularNumber.copyWith(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusFilters.map((status) {
                    final selected = _selectedStatus == status;
                    final badgeNum = status == 'Semua'
                        ? all.length
                        : _countByStatus(status);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(status),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white.withValues(alpha: 0.16)
                                    : AppColors.bgWarm,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$badgeNum',
                                style: AppTheme.tabularNumber.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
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
              if (_pendingQueueCount > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.amberBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cloud_upload_outlined,
                        size: 18,
                        color: AppColors.amberText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$_pendingQueueCount laporan menunggu sinkronisasi.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.amberText,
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
                            : const Text('Kirim Sekarang'),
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
                    color: AppColors.amberBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.amberBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.amberText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Menampilkan riwayat tersimpan. Server error: $_error',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.amberText,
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
        Expanded(
          child: _isLoading
              ? const ComplaintListSkeleton()
              : _error != null && _complaints.isEmpty
              ? ErrorStateBox(
                  message: _error!,
                  onRetry: () => loadComplaints(forceRefresh: true),
                )
              : filtered.isEmpty
              ? EmptyStateBox(
                  icon: Icons.receipt_long_outlined,
                  title: _selectedStatus == 'Semua'
                      ? 'Belum ada pengaduan'
                      : 'Tidak ada laporan $_selectedStatus',
                  subtitle: _selectedStatus == 'Semua'
                      ? 'Temukan fasilitas rusak atau kendala di kampus dan kirim laporan pertamamu.'
                      : 'Coba pilih filter status lain atau tarik layar untuk memuat ulang.',
                  actionLabel: _selectedStatus == 'Semua'
                      ? 'Buat Laporan'
                      : 'Lihat Semua',
                  onAction: _selectedStatus == 'Semua'
                      ? widget.onCreatePressed
                      : () => setState(() => _selectedStatus = 'Semua'),
                )
              : RefreshIndicator(
                  onRefresh: () => loadComplaints(forceRefresh: true),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final id = item['id']?.toString() ?? '';
                      return ComplaintCard(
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
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _heroSummaryCard({
    required String value,
    required String label,
    required Color accent,
    required Color badgeBg,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: AppTheme.tabularNumber.copyWith(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.05,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              label == 'Selesai'
                  ? Icons.verified_rounded
                  : Icons.pending_actions_rounded,
              size: 18,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
