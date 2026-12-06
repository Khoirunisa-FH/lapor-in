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

  void _openFullScreenPhoto(String photoUrl, String title) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: AppMotion.standard,
        reverseTransitionDuration: AppMotion.medium,
        pageBuilder: (_, _, _) => FullScreenPhotoViewer(
          imageUrl: photoUrl,
          heroTag: complaintHeroTag(widget.complaintId),
          title: title,
        ),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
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

    final bool? confirmed = await showSmoothBottomSheet<bool>(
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
                    'Perbarui Status Pengaduan',
                    style: AppTypography.sectionTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _detail!['ticket_code']?.toString() ??
                        'Tiket #${widget.complaintId}',
                    style: AppTypography.mono.copyWith(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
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
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(_hasUpdated),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Detail Pengaduan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                ticketCode,
                style: AppTypography.mono.copyWith(
                  fontSize: 11.5,
                  color: AppColors.accentSky,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: _fetchDetail,
            ),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.primaryPressed),
          ),
        ),
        bottomNavigationBar: widget.isSarpras && data != null
            ? SafeArea(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: AppPrimaryButton(
                    label: 'Tindak Lanjut & Ubah Status',
                    icon: Icons.edit_note_rounded,
                    isLoading: _isUpdatingStatus,
                    onPressed: _openUpdateStatusSheet,
                    height: 50,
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
                    ShimmerBlock(height: 210, radius: 16),
                    SizedBox(height: 16),
                    ShimmerBlock(height: 88, radius: 16),
                    SizedBox(height: 12),
                    ShimmerBlock(height: 120, radius: 16),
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
                color: AppColors.primary,
                onRefresh: _fetchDetail,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                      children: [
                        if (_error != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.pendingBg,
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                              border: Border.all(
                                color: AppColors.pendingBorder,
                              ),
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
                                    'Menampilkan data terakhir. Gagal sinkron: $_error',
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
                        _buildPhotoCard(
                          data['photo_url']?.toString(),
                          data['title']?.toString() ?? ticketCode,
                        ),
                        const SizedBox(height: 14),
                        _buildStatusProgressCard(
                          data['status']?.toString() ?? 'Menunggu',
                        ),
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
              ),
      ),
    );
  }

  Widget _buildPhotoCard(String? photoUrl, String title) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return Container(
        height: 164,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.image_not_supported_outlined,
                color: AppColors.inkMuted,
              ),
              SizedBox(height: 6),
              Text(
                'Tidak ada foto lampiran',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final heroTag = complaintHeroTag(widget.complaintId);
    return ScaleTapWrapper(
      onTap: () => _openFullScreenPhoto(photoUrl, title),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Hero(
              tag: heroTag,
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.network(
                  photoUrl,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const ShimmerBlock(
                      height: double.infinity,
                      radius: 0,
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.secondaryFill,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.inkMuted,
                            size: 28,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Gagal memuat foto bukti',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.zoom_in_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Perbesar',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Visual step progress timeline: Menunggu -> Diproses -> Selesai.
  Widget _buildStatusProgressCard(String rawStatus) {
    final normalized = AppFormatters.normalizeStatus(rawStatus);
    final isRejected = normalized == 'Ditolak';
    final int currentStep = switch (normalized) {
      'Diproses' => 1,
      'Selesai' => 2,
      _ => 0,
    };

    const steps = ['Menunggu', 'Diproses', 'Selesai'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Progres Penanganan', style: AppTypography.cardTitle),
              const Spacer(),
              StatusBadge(status: rawStatus, compact: true),
            ],
          ),
          const SizedBox(height: 16),
          if (isRejected)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.rejectedBg,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(color: AppColors.rejectedBorder),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    size: 18,
                    color: AppColors.rejectedText,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pengaduan ini berstatus Ditolak. Periksa catatan petugas di riwayat aktivitas.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.rejectedText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: List.generate(steps.length * 2 - 1, (i) {
                if (i.isOdd) {
                  final leftStep = i ~/ 2;
                  final reached = currentStep > leftStep;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: AppMotion.standard,
                      curve: AppMotion.easeOut,
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: reached ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  );
                }

                final stepIndex = i ~/ 2;
                final isCompleted = stepIndex < currentStep;
                final isActive = stepIndex == currentStep;
                final Color circleBg = isCompleted || isActive
                    ? AppColors.primary
                    : AppColors.secondaryFill;

                return Column(
                  children: [
                    AnimatedContainer(
                      duration: AppMotion.standard,
                      curve: AppMotion.easeOut,
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: circleBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isCompleted || isActive
                              ? AppColors.primary
                              : AppColors.borderStrong,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isCompleted
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Colors.white,
                            )
                          : Text(
                              '${stepIndex + 1}',
                              style: AppTypography.tabular.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? Colors.white
                                    : AppColors.inkSecondary,
                              ),
                            ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      steps[stepIndex],
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isActive || isCompleted
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: isActive || isCompleted
                            ? AppColors.ink
                            : AppColors.inkMuted,
                      ),
                    ),
                  ],
                );
              }),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(Map<String, dynamic> data) {
    final category = AppFormatters.categoryLabel(data['category']?.toString());
    final priority = data['priority']?.toString();
    final title = data['title']?.toString() ?? 'Tanpa Judul';
    final description = data['description']?.toString() ?? '-';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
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
              PriorityPill(priority: priority),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondaryFill,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  category,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: AppTypography.pageTitle.copyWith(fontSize: 19)),
          const SizedBox(height: 8),
          Text(description, style: AppTypography.body),
        ],
      ),
    );
  }

  Widget _buildMetadataCard(Map<String, dynamic> data) {
    final facility = data['facility'] is Map
        ? Map<String, dynamic>.from(data['facility'] as Map)
        : null;
    final facilityName =
        facility?['name']?.toString() ??
        'Fasilitas #${data['facility_id'] ?? '-'}';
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
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informasi Lokasi & Pelapor',
            style: AppTypography.sectionTitle,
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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.secondaryFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.inkSecondary),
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
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Timeline Aktivitas',
                style: AppTypography.sectionTitle,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondaryFill,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '${logs.length} log',
                  style: AppTypography.tabular.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (logs.isEmpty)
            const Text(
              'Belum ada catatan aktivitas dari petugas.',
              style: AppTypography.body,
            )
          else
            Column(
              children: List.generate(logs.length, (index) {
                final log = logs[index];
                final isLast = index == logs.length - 1;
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

                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 20,
                        child: Column(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                color: isLast
                                    ? AppColors.primary
                                    : AppColors.borderStrong,
                                shape: BoxShape.circle,
                              ),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  color: AppColors.border,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(
                                AppRadius.control,
                              ),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    StatusBadge(
                                      status: logStatus,
                                      compact: true,
                                    ),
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
                                    height: 1.45,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Oleh: $actorName',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}
