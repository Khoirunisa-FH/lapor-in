import 'dart:async';
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

String complaintHeroTag(String complaintId) => 'complaint-photo-$complaintId';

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
    return c[0].toUpperCase() + c.substring(1).toLowerCase();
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
    return '$dd $mm $yyyy • $hh:$min';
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
        ? AppColors.rejectedText
        : isSuccess
        ? AppColors.accentGreen
        : AppColors.primary;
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
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

/// Tactile press micro-interaction: scales smoothly to 0.97x on touch/click.
class ScaleTapWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final Duration duration;
  final BorderRadius? borderRadius;

  const ScaleTapWrapper({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.duration = AppMotion.fast,
    this.borderRadius,
  });

  @override
  State<ScaleTapWrapper> createState() => _ScaleTapWrapperState();
}

class _ScaleTapWrapperState extends State<ScaleTapWrapper> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? widget.pressedScale : 1.0,
          duration: widget.duration,
          curve: AppMotion.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Staggered fade + 12px upward slide entrance (40ms per item on initial load).
class StaggeredEntrance extends StatefulWidget {
  final int index;
  final Widget child;
  final Duration duration;

  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
  });

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: AppMotion.easeOut,
    );
    _opacity = Tween<double>(begin: 0, end: 1).animate(curved);
    _offset = Tween<Offset>(
      begin: const Offset(0, 12),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = (widget.index.clamp(0, 8)) * 40;
    if (delayMs == 0) {
      _controller.forward();
    } else {
      _delayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        return Opacity(
          opacity: _opacity.value,
          child: Transform.translate(offset: _offset.value, child: child),
        );
      },
    );
  }
}

/// Fixed-height tactile primary button with integrated loading spinner.
class AppPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double height;
  final bool fullWidth;

  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
    this.height = 48,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;

    final Widget buttonSurface = AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.easeOut,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: enabled
            ? backgroundColor
            : isLoading
            ? backgroundColor.withValues(alpha: 0.85)
            : AppColors.borderStrong,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        switchInCurve: AppMotion.easeOut,
        switchOutCurve: AppMotion.easeOut,
        child: isLoading
            ? SizedBox(
                key: const ValueKey('loading'),
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: foregroundColor,
                ),
              )
            : Row(
                key: const ValueKey('label'),
                mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: foregroundColor),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foregroundColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );

    return ScaleTapWrapper(
      onTap: enabled ? onPressed : null,
      child: fullWidth
          ? SizedBox(width: double.infinity, child: buttonSurface)
          : buttonSurface,
    );
  }
}

/// High-contrast semantic status badge scannable in < 0.5s.
class StatusBadge extends StatelessWidget {
  final String status;
  final bool compact;

  const StatusBadge({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final normalized = AppFormatters.normalizeStatus(status);
    late final Color bg;
    late final Color border;
    late final Color text;

    switch (normalized) {
      case 'Diproses':
        bg = AppColors.progressBg;
        border = AppColors.progressBorder;
        text = AppColors.progressText;
        break;
      case 'Selesai':
        bg = AppColors.resolvedBg;
        border = AppColors.resolvedBorder;
        text = AppColors.resolvedText;
        break;
      case 'Ditolak':
        bg = AppColors.rejectedBg;
        border = AppColors.rejectedBorder;
        text = AppColors.rejectedText;
        break;
      default:
        bg = AppColors.pendingBg;
        border = AppColors.pendingBorder;
        text = AppColors.pendingText;
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: text, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            normalized,
            style: TextStyle(
              color: text,
              fontSize: compact ? 11.5 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Backward-compatible alias for StatusBadge.
typedef StatusPill = StatusBadge;

class PriorityPill extends StatelessWidget {
  final String? priority;

  const PriorityPill({super.key, this.priority});

  @override
  Widget build(BuildContext context) {
    final isHigh = (priority ?? '').toLowerCase() == 'high';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isHigh ? AppColors.pendingBg : AppColors.secondaryFill,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isHigh ? AppColors.pendingBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHigh ? Icons.bolt_rounded : Icons.remove_rounded,
            size: 13,
            color: isHigh ? AppColors.pendingText : AppColors.inkSecondary,
          ),
          const SizedBox(width: 3),
          Text(
            isHigh ? 'Prioritas Tinggi' : 'Normal',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isHigh ? AppColors.pendingText : AppColors.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile animated horizontal filter chip with optional tabular count.
class AnimatedFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  const AnimatedFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleTapWrapper(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.medium,
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.inkSecondary,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.18)
                      : AppColors.secondaryFill,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$count',
                  style: AppTypography.tabular.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Crisp KPI metric card with tabular numerals and semantic dot.
class KpiMetricTile extends StatelessWidget {
  final String label;
  final int count;
  final Color dotColor;
  final VoidCallback? onTap;
  final bool isSelected;

  const KpiMetricTile({
    super.key,
    required this.label,
    required this.count,
    required this.dotColor,
    this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ScaleTapWrapper(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.medium,
          curve: AppMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primarySoft : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '$count',
                style: AppTypography.tabular.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  letterSpacing: -0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 60fps sweeping gradient shimmer block for realistic skeleton loading.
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
      duration: const Duration(milliseconds: 1250),
    )..repeat();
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
        final double slide = (_controller.value * 2) - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.2 + slide, 0),
              end: Alignment(0.8 + slide, 0),
              colors: const [
                Color(0xFFDDE6FA),
                Color(0xFFF2F6FF),
                Color(0xFFDDE6FA),
              ],
            ),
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBlock(height: 152, radius: 12),
              SizedBox(height: 12),
              Row(
                children: [
                  ShimmerBlock(width: 112, height: 22, radius: 999),
                  Spacer(),
                  ShimmerBlock(width: 84, height: 24, radius: 999),
                ],
              ),
              SizedBox(height: 10),
              ShimmerBlock(width: 220, height: 18, radius: 8),
              SizedBox(height: 8),
              ShimmerBlock(width: 164, height: 14, radius: 8),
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
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              ShimmerBlock(width: 48, height: 48, radius: 12),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBlock(width: 90, height: 14, radius: 6),
                    SizedBox(height: 8),
                    ShimmerBlock(height: 16, radius: 6),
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

class ReportSkeleton extends StatelessWidget {
  const ReportSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBlock(width: 140, height: 18, radius: 8),
              SizedBox(height: 16),
              ShimmerBlock(height: 18, radius: 8),
              SizedBox(height: 12),
              ShimmerBlock(height: 18, radius: 8),
              SizedBox(height: 12),
              ShimmerBlock(width: 200, height: 18, radius: 8),
            ],
          ),
        ),
      ],
    );
  }
}

/// Modern dashed rounded border container for photo upload dropzone.
class DashedBorderBox extends StatelessWidget {
  final Widget child;
  final Color color;
  final double radius;
  final Color fillColor;

  const DashedBorderBox({
    super.key,
    required this.child,
    this.color = AppColors.borderStrong,
    this.radius = AppRadius.card,
    this.fillColor = AppColors.secondaryFill,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(color: color, radius: radius),
      child: Container(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: child,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedRRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const double dashLength = 7;
    const double gapLength = 5;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final double next = (distance + dashLength).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

/// Clean tactile facility card with monospace code, vital badge, and report action.
class FacilityCard extends StatelessWidget {
  final Map<String, dynamic> facility;
  final VoidCallback? onReport;

  const FacilityCard({super.key, required this.facility, this.onReport});

  @override
  Widget build(BuildContext context) {
    final id = facility['id']?.toString() ?? '-';
    final code = facility['code']?.toString() ?? 'FAC-$id';
    final name =
        facility['name']?.toString() ??
        facility['nama_fasilitas']?.toString() ??
        'Fasilitas #$id';
    final location =
        facility['location']?.toString() ??
        facility['lokasi']?.toString() ??
        '';
    final isVital = facility['is_vital'] == true;

    return ScaleTapWrapper(
      onTap: onReport,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isVital ? AppColors.pendingBg : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.control),
                border: Border.all(
                  color: isVital
                      ? AppColors.pendingBorder
                      : AppColors.primaryBorder,
                ),
              ),
              child: Icon(
                isVital ? Icons.bolt_rounded : Icons.apartment_rounded,
                color: isVital ? AppColors.pendingText : AppColors.primary,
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
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryFill,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          code,
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      if (isVital)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.pendingBg,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: AppColors.pendingBorder),
                          ),
                          child: const Text(
                            'Vital',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.pendingText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle,
                  ),
                  if (location.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (onReport != null) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Text(
                  'Lapor',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tactile complaint ticket card with 16:9 Hero photo thumbnail, shimmer loader & fallback.
class ComplaintTicketCard extends StatelessWidget {
  final Map<String, dynamic> complaint;
  final VoidCallback onTap;
  final Widget? trailingAction;
  final bool showReporter;

  const ComplaintTicketCard({
    super.key,
    required this.complaint,
    required this.onTap,
    this.trailingAction,
    this.showReporter = false,
  });

  @override
  Widget build(BuildContext context) {
    final id = complaint['id']?.toString() ?? '';
    final title =
        complaint['title']?.toString() ??
        complaint['judul']?.toString() ??
        'Tanpa Judul';
    final ticketCode =
        complaint['ticket_code']?.toString() ?? '#${id.isEmpty ? '-' : id}';
    final status = complaint['status']?.toString() ?? 'Menunggu';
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

    final reporterMap = complaint['user'] is Map
        ? Map<String, dynamic>.from(complaint['user'] as Map)
        : null;
    final reporterName = reporterMap?['name']?.toString();

    return ScaleTapWrapper(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (photoUrl != null && photoUrl.isNotEmpty) ...[
              _buildHeroPhoto(id, photoUrl),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryFill,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    ticketCode,
                    style: AppTypography.mono.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const Spacer(),
                StatusBadge(status: status, compact: true),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.cardTitle,
            ),
            const SizedBox(height: 6),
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
                    facilityCode != null && facilityCode.isNotEmpty
                        ? '$facilityCode • $facilityName'
                        : facilityName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (showReporter && reporterName != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.person_outline_rounded,
                    size: 14,
                    color: AppColors.inkMuted,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      reporterName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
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
                      color: AppColors.inkSecondary,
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
                        'Detail',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                      SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroPhoto(String id, String photoUrl) {
    final Widget imageWidget = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const ShimmerBlock(height: double.infinity, radius: 12);
          },
          errorBuilder: (_, _, _) => Container(
            color: AppColors.secondaryFill,
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_not_supported_outlined,
                    size: 18,
                    color: AppColors.inkMuted,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Foto bukti belum tersedia',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (id.isEmpty) return imageWidget;
    return Hero(tag: complaintHeroTag(id), child: imageWidget);
  }
}

typedef ComplaintCard = ComplaintTicketCard;

/// Full-screen tap-to-zoom image viewer with Hero transition.
class FullScreenPhotoViewer extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  final String title;

  const FullScreenPhotoViewer({
    super.key,
    required this.imageUrl,
    required this.heroTag,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F17),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Hero(
          tag: heroTag,
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const CircularProgressIndicator(color: Colors.white);
              },
              errorBuilder: (_, _, _) => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 40,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Gagal memuat foto resolusi penuh',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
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
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(icon, size: 26, color: AppColors.inkSecondary),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.sectionTitle,
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(fontSize: 13),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  fullWidth: false,
                  height: 44,
                ),
              ],
            ],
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
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.rejectedBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.rejectedBg,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.rejectedText,
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Gagal Memuat Data', style: AppTypography.cardTitle),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.inkSecondary,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 16),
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

class AppBottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppBottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Royal Sapphire tactile bottom navigation bar with vibrant Sky Cyan active pill.
class AppBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final List<AppBottomNavItem> items;
  final ValueChanged<int> onTap;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(top: BorderSide(color: AppColors.primaryPressed, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;
              return Expanded(
                child: ScaleTapWrapper(
                  onTap: () => onTap(index),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: AppMotion.medium,
                        curve: AppMotion.easeOut,
                        padding: EdgeInsets.symmetric(
                          horizontal: selected ? 18 : 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.accentSky
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Icon(
                          selected ? item.activeIcon : item.icon,
                          size: 21,
                          color: selected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.68),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedDefaultTextStyle(
                        duration: AppMotion.medium,
                        curve: AppMotion.easeOut,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.72),
                        ),
                        child: Text(item.label),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Smoothly animated modal bottom sheet helper (280ms slide-up).
Future<T?> showSmoothBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.ink.withValues(alpha: 0.42),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 280),
      reverseDuration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: builder,
  );
}
