import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class AppFormatters {
  static String normalizeStatus(String? raw) {
    final s = (raw ?? '').trim().toLowerCase();
    if (s == 'diproses' || s == 'in_progress' || s == 'process') {
      return 'Diproses';
    }
    if (s == 'selesai' || s == 'resolved' || s == 'done') {
      return 'Selesai';
    }
    if (s == 'ditolak' || s == 'rejected') {
      return 'Ditolak';
    }
    return 'Menunggu';
  }

  static String categoryLabel(String? raw) {
    final c = (raw ?? '').trim();
    if (c.isEmpty) return 'Umum';
    switch (c.toLowerCase()) {
      case 'ac':
        return 'AC / Pendingin';
      case 'kelistrikan':
        return 'Kelistrikan';
      case 'proyektor':
        return 'Proyektor';
      case 'sipil':
        return 'Sipil';
      case 'jaringan':
        return 'Jaringan';
      case 'fasilitas':
        return 'Fasilitas';
      case 'kebersihan':
        return 'Kebersihan';
      case 'keamanan':
        return 'Keamanan';
      case 'akademik':
        return 'Akademik';
      default:
        return c[0].toUpperCase() + c.substring(1).toLowerCase();
    }
  }

  static String formatDateTime(String? isoString) {
    if (isoString == null || isoString.trim().isEmpty) return '-';
    final parsed = DateTime.tryParse(isoString);
    if (parsed == null) return isoString;
    final local = parsed.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dd = local.day.toString().padLeft(2, '0');
    final mm = months[local.month - 1];
    final yyyy = local.year;
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd $mm $yyyy, $hh:$min';
  }

  static String formatShortSyncTime(DateTime? time) {
    if (time == null) return 'Belum disinkronkan';
    final local = time.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm • $hh:$min';
  }
}

class AppSnackbar {
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    if (!context.mounted) return;
    final Color bg = isError
        ? AppColors.roseText
        : isSuccess
        ? AppColors.emeraldText
        : AppColors.obsidian;
    final IconData icon = isError
        ? Icons.error_outline_rounded
        : isSuccess
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

class StatusPill extends StatelessWidget {
  final String status;
  final bool compact;
  final bool uppercase;

  const StatusPill({
    super.key,
    required this.status,
    this.compact = false,
    this.uppercase = false,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = AppFormatters.normalizeStatus(status);
    late final Color bg;
    late final Color text;
    late final Color border;
    late final IconData icon;

    switch (normalized) {
      case 'Diproses':
        bg = AppColors.cobaltSoft;
        text = AppColors.cobalt;
        border = AppColors.cobaltBorder;
        icon = Icons.autorenew_rounded;
        break;
      case 'Selesai':
        bg = AppColors.emeraldBg;
        text = AppColors.emeraldText;
        border = AppColors.emeraldBorder;
        icon = Icons.check_circle_rounded;
        break;
      case 'Ditolak':
        bg = AppColors.roseBg;
        text = AppColors.roseText;
        border = AppColors.roseBorder;
        icon = Icons.cancel_rounded;
        break;
      default:
        bg = AppColors.amberBg;
        text = AppColors.amberText;
        border = AppColors.amberBorder;
        icon = Icons.schedule_rounded;
        break;
    }

    final label = uppercase ? normalized.toUpperCase() : normalized;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3.5 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(compact ? 7 : 999),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 11.5 : 13, color: text),
          const SizedBox(width: 4.5),
          Text(
            label,
            style: TextStyle(
              color: text,
              fontSize: compact ? 10.5 : 12,
              fontWeight: FontWeight.w800,
              letterSpacing: uppercase ? 0.5 : -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class PriorityPill extends StatelessWidget {
  final String? priority;
  final bool compact;

  const PriorityPill({super.key, this.priority, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isHigh = (priority ?? '').toLowerCase() == 'high';
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9,
        vertical: compact ? 3.5 : 4.5,
      ),
      decoration: BoxDecoration(
        color: isHigh ? AppColors.coralSoft : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(compact ? 7 : 9),
        border: Border.all(
          color: isHigh ? AppColors.coralBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHigh ? Icons.bolt_rounded : Icons.low_priority_rounded,
            size: compact ? 12 : 13,
            color: isHigh ? AppColors.coral : AppColors.inkMuted,
          ),
          const SizedBox(width: 3.5),
          Text(
            isHigh
                ? (compact ? 'PRIORITAS TINGGI' : 'Prioritas Tinggi')
                : 'Normal',
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
              letterSpacing: isHigh && compact ? 0.4 : 0,
              color: isHigh ? AppColors.coral : AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class ShimmerBlock extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const ShimmerBlock({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  State<ShimmerBlock> createState() => _ShimmerBlockState();
}

class _ShimmerBlockState extends State<ShimmerBlock>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          AppColors.bgWarm,
          AppColors.borderSoft,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

class ComplaintListSkeleton extends StatelessWidget {
  final int count;

  const ComplaintListSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.cardSoft,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBlock(width: 110, height: 14, radius: 6),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        ShimmerBlock(width: 74, height: 22, radius: 7),
                        SizedBox(width: 8),
                        ShimmerBlock(width: 96, height: 22, radius: 7),
                      ],
                    ),
                    SizedBox(height: 10),
                    ShimmerBlock(width: 190, height: 17, radius: 7),
                    SizedBox(height: 8),
                    ShimmerBlock(width: 145, height: 13, radius: 6),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const ShimmerBlock(width: 72, height: 72, radius: 14),
            ],
          ),
        );
      },
    );
  }
}

class FacilityListSkeleton extends StatelessWidget {
  final int count;

  const FacilityListSkeleton({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: count,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.cardSoft,
          ),
          child: const Row(
            children: [
              ShimmerBlock(width: 48, height: 48, radius: 14),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBlock(width: 92, height: 14, radius: 6),
                    SizedBox(height: 8),
                    ShimmerBlock(height: 16, radius: 8),
                  ],
                ),
              ),
              SizedBox(width: 12),
              ShimmerBlock(width: 68, height: 34, radius: 12),
            ],
          ),
        );
      },
    );
  }
}

class EmptyStateBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateBox({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.cardSoft,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.bgWarm,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(icon, size: 26, color: AppColors.inkSecondary),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.inkMuted,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ErrorStateBox extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorStateBox({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.roseBorder),
              boxShadow: AppShadows.cardSoft,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.roseBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.roseText,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Gagal Memuat Data',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.inkMuted,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ComplaintCard extends StatelessWidget {
  final Map<String, dynamic> complaint;
  final VoidCallback onTap;
  final Widget? trailingAction;
  final bool showReporter;

  const ComplaintCard({
    super.key,
    required this.complaint,
    required this.onTap,
    this.trailingAction,
    this.showReporter = false,
  });

  @override
  Widget build(BuildContext context) {
    final title =
        complaint['title']?.toString() ??
        complaint['judul']?.toString() ??
        'Tanpa Judul';
    final ticketCode =
        complaint['ticket_code']?.toString() ?? '#${complaint['id'] ?? '-'}';
    final status = complaint['status']?.toString() ?? 'Menunggu';
    final priority = complaint['priority']?.toString();
    final isHighPriority = (priority ?? '').toLowerCase() == 'high';
    final category = AppFormatters.categoryLabel(
      complaint['category']?.toString(),
    );
    final photoUrl = complaint['photo_url']?.toString();
    final createdAt = AppFormatters.formatDateTime(
      complaint['created_at']?.toString(),
    );

    final facilityMap = complaint['facility'] is Map
        ? Map<String, dynamic>.from(complaint['facility'] as Map)
        : null;
    final facilityName =
        facilityMap?['name']?.toString() ??
        (complaint['facility_id'] != null
            ? 'Fasilitas #${complaint['facility_id']}'
            : '-');
    final facilityCode = facilityMap?['code']?.toString();
    final locationLabel = facilityCode != null && facilityCode.isNotEmpty
        ? '$facilityCode • $facilityName'
        : facilityName;

    final reporterMap = complaint['user'] is Map
        ? Map<String, dynamic>.from(complaint['user'] as Map)
        : null;
    final reporterName = reporterMap?['name']?.toString();

    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: AppShadows.cardSoft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                ticketCode,
                                style: AppTheme.monoStyle.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppColors.borderSoft,
                                  ),
                                ),
                                child: Text(
                                  category,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              StatusPill(
                                status: status,
                                compact: true,
                                uppercase: true,
                              ),
                              if (isHighPriority)
                                const PriorityPill(
                                  priority: 'high',
                                  compact: true,
                                ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              height: 1.28,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  locationLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.inkMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (hasPhoto) ...[
                      const SizedBox(width: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: AppColors.bgWarm,
                            border: Border.all(color: AppColors.borderSoft),
                          ),
                          child: Image.network(
                            photoUrl,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 20,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (showReporter && reporterName != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: AppColors.inkMuted,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          'Pelapor: $reporterName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.inkSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_outlined,
                      size: 13.5,
                      color: AppColors.inkMuted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        createdAt,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.inkMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (trailingAction != null)
                      trailingAction!
                    else
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lihat Detail',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.cobalt,
                            ),
                          ),
                          SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: AppColors.cobalt,
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
