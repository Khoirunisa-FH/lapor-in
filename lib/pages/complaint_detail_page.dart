import 'package:flutter/material.dart';

import '../repositories/lapor_in_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_components.dart';

class ComplaintDetailPage extends StatefulWidget {
  final String complaintId;
  final Map<String, dynamic>? initialData;
  final bool isSarpras;

  const ComplaintDetailPage({
    super.key,
    required this.complaintId,
    this.initialData,
    this.isSarpras = false,
  });

  @override
  State<ComplaintDetailPage> createState() => _ComplaintDetailPageState();
}

class _ComplaintDetailPageState extends State<ComplaintDetailPage> {
  final LaporInRepository _repository = LaporInRepository();

  Map<String, dynamic>? _detail;
  bool _isLoading = true;
  bool _isUpdatingStatus = false;
  bool _hasUpdated = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialData;
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = _detail == null;
      _error = null;
    });

    try {
      final data = await _repository.getComplaintDetail(widget.complaintId);
      if (!mounted) return;
      setState(() {
        if (data.isNotEmpty) {
          _detail = data;
        }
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

  Future<void> _openUpdateStatusSheet() async {
    if (_detail == null || _isUpdatingStatus) return;

    String selectedStatus = AppFormatters.normalizeStatus(
      _detail!['status']?.toString(),
    );
    if (!['Menunggu', 'Diproses', 'Selesai'].contains(selectedStatus)) {
      selectedStatus = 'Menunggu';
    }
    final notesController = TextEditingController();

    final bool? confirmed = await showModalBottomSheet<bool>(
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
                    'Perbarui Status Pengaduan',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _detail!['ticket_code']?.toString() ??
                        'Tiket #${widget.complaintId}',
                    style: AppTheme.monoStyle.copyWith(
                      fontSize: 12,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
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
                      final isSelected = selectedStatus == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        onSelected: (_) {
                          setSheetState(() => selectedStatus = status);
                        },
                        selectedColor: AppColors.ink,
                        backgroundColor: AppColors.bgWarm,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        side: BorderSide(
                          color: isSelected ? AppColors.ink : AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Penanganan (Opsional)',
                      hintText:
                          'Misal: Teknisi sedang menuju lokasi untuk pengecekan.',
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
                          child: const Text('Simpan Status'),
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

    if (confirmed == true && mounted) {
      setState(() => _isUpdatingStatus = true);
      try {
        final updated = await _repository.updateComplaintStatus(
          complaintId: widget.complaintId,
          status: selectedStatus,
          notes: notesController.text,
        );
        if (!mounted) return;
        setState(() {
          if (updated.isNotEmpty) {
            _detail = updated;
          }
          _hasUpdated = true;
        });
        AppSnackbar.show(
          context,
          'Status diperbarui menjadi $selectedStatus.',
          isSuccess: true,
        );
        await _fetchDetail();
      } catch (e) {
        if (!mounted) return;
        AppSnackbar.show(context, e.toString(), isError: true);
      } finally {
        if (mounted) {
          setState(() => _isUpdatingStatus = false);
        }
      }
    }

    notesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _detail;
    final ticketCode =
        data?['ticket_code']?.toString() ?? '#${widget.complaintId}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_hasUpdated);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_hasUpdated),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Pengaduan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              Text(
                ticketCode,
                style: AppTheme.monoStyle.copyWith(
                  fontSize: 11.5,
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _fetchDetail,
            ),
          ],
        ),
        bottomNavigationBar: widget.isSarpras && data != null
            ? SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cobalt,
                    ),
                    onPressed: _isUpdatingStatus
                        ? null
                        : _openUpdateStatusSheet,
                    icon: _isUpdatingStatus
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.edit_note_rounded),
                    label: Text(
                      _isUpdatingStatus
                          ? 'Menyimpan...'
                          : 'Tindak Lanjut & Ubah Status',
                    ),
                  ),
                ),
              )
            : null,
        body: _isLoading
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBlock(height: 210, radius: 18),
                    SizedBox(height: 16),
                    ShimmerBlock(width: 160, height: 24, radius: 999),
                    SizedBox(height: 12),
                    ShimmerBlock(height: 28, radius: 8),
                    SizedBox(height: 10),
                    ShimmerBlock(height: 90, radius: 16),
                  ],
                ),
              )
            : data == null && _error != null
            ? ErrorStateBox(message: _error!, onRetry: _fetchDetail)
            : data == null
            ? const EmptyStateBox(
                icon: Icons.search_off_rounded,
                title: 'Pengaduan tidak ditemukan',
                subtitle: 'Data detail tiket tidak tersedia saat ini.',
              )
            : RefreshIndicator(
                onRefresh: _fetchDetail,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (_error != null) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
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
                                'Menampilkan data terakhir. Gagal sinkron detail: $_error',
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
                    _buildPhotoCard(data['photo_url']?.toString()),
                    const SizedBox(height: 14),
                    _buildHeaderCard(data),
                    const SizedBox(height: 14),
                    _buildMetadataCard(data),
                    const SizedBox(height: 14),
                    _buildLogsSection(data['logs']),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPhotoCard(String? photoUrl) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return Container(
        height: 150,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.image_not_supported_outlined, color: AppColors.inkMuted),
              SizedBox(height: 6),
              Text(
                'Tidak ada foto lampiran',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: AppColors.bgWarm,
              child: const Center(child: CircularProgressIndicator()),
            );
          },
          errorBuilder: (_, _, _) => Container(
            color: AppColors.bgWarm,
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.broken_image_outlined, color: AppColors.inkMuted),
                  SizedBox(height: 6),
                  Text(
                    'Gagal memuat foto bukti',
                    style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Map<String, dynamic> data) {
    final status = data['status']?.toString() ?? 'Menunggu';
    final category = AppFormatters.categoryLabel(data['category']?.toString());
    final priority = data['priority']?.toString();
    final title = data['title']?.toString() ?? 'Tanpa Judul';
    final description = data['description']?.toString() ?? '-';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(status: status),
              PriorityPill(priority: priority),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgWarm,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.25,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataCard(Map<String, dynamic> data) {
    final facility = data['facility'] is Map
        ? Map<String, dynamic>.from(data['facility'] as Map)
        : null;
    final facilityName =
        facility?['name']?.toString() ?? 'Fasilitas #${data['facility_id'] ?? '-'}';
    final facilityCode = facility?['code']?.toString() ?? '-';
    final isVital = facility?['is_vital'] == true;

    final user = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : null;
    final reporterName = user?['name']?.toString() ?? '-';
    final reporterId = user?['nim_nip']?.toString() ?? '-';

    final createdAt = AppFormatters.formatDateTime(
      data['created_at']?.toString(),
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Lokasi & Pelapor',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          _infoRow(
            Icons.apartment_rounded,
            'Fasilitas',
            '$facilityName ($facilityCode)${isVital ? ' • Vital' : ''}',
          ),
          const SizedBox(height: 12),
          _infoRow(
            Icons.person_outline_rounded,
            'Pelapor',
            '$reporterName • $reporterId',
          ),
          const SizedBox(height: 12),
          _infoRow(Icons.calendar_today_outlined, 'Waktu Lapor', createdAt),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.bgWarm,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: AppColors.inkSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogsSection(dynamic rawLogs) {
    final List<Map<String, dynamic>> logs = [];
    if (rawLogs is List) {
      for (final item in rawLogs) {
        if (item is Map) {
          logs.add(Map<String, dynamic>.from(item));
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Riwayat Aktivitas Tiket',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${logs.length} log',
                style: AppTheme.tabularNumber.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (logs.isEmpty)
            const Text(
              'Belum ada catatan aktivitas dari petugas.',
              style: TextStyle(fontSize: 13, color: AppColors.inkMuted),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final log = logs[index];
                final logStatus = log['status']?.toString() ?? 'Menunggu';
                final notes =
                    log['notes']?.toString() ??
                    log['note']?.toString() ??
                    'Tidak ada catatan.';
                final actor = log['actor'] is Map
                    ? Map<String, dynamic>.from(log['actor'] as Map)
                    : null;
                final actorName = actor?['name']?.toString() ?? 'Sistem';
                final time = AppFormatters.formatDateTime(
                  log['created_at']?.toString(),
                );

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: BoxDecoration(
                            color: index == logs.length - 1
                                ? AppColors.cobalt
                                : AppColors.inkMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                StatusPill(status: logStatus, compact: true),
                                const Spacer(),
                                Text(
                                  time,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              notes,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.ink,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Oleh: $actorName',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
