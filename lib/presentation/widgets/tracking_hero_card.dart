import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/location_record.dart';
import '../theme/app_theme.dart';

class TrackingHeroCard extends StatefulWidget {
  const TrackingHeroCard({
    super.key,
    required this.isTracking,
    required this.isOnline,
    required this.isSyncing,
    required this.latestRecord,
    required this.recentRecords,
    required this.onToggleTracking,
  });

  final bool isTracking;
  final bool isOnline;
  final bool isSyncing;
  final LocationRecord? latestRecord;
  final List<LocationRecord> recentRecords;
  final VoidCallback onToggleTracking;

  @override
  State<TrackingHeroCard> createState() => _TrackingHeroCardState();
}

class _TrackingHeroCardState extends State<TrackingHeroCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isTracking) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant TrackingHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isTracking && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isTracking && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _compassDirection(double heading) {
    const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    final index = ((heading + 22.5) % 360) ~/ 45;
    return dirs[index];
  }

  @override
  Widget build(BuildContext context) {
    final latest = widget.latestRecord;

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyDark, AppColors.navySurface],
        ),
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyDark.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LivePulseIndicator(
                isTracking: widget.isTracking,
                animation: _pulseController,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isTracking
                          ? 'GPS Tracking Active'
                          : 'GPS Tracking Standby',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Driver ${AppConstants.defaultDriverId} • GPS Feed',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _ConnectivityPill(
                isOnline: widget.isOnline,
                isSyncing: widget.isSyncing,
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Live route visualizer
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.09),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CustomPaint(
                painter: _MiniRoutePainter(
                  records: widget.recentRecords.take(20).toList(),
                  isTracking: widget.isTracking,
                ),
                child: latest == null
                    ? Center(
                        child: Text(
                          'Tap Start Tracking to record live route',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 12.5,
                          ),
                        ),
                      )
                    : Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navyDark.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${latest.latitude.toStringAsFixed(5)}, ${latest.longitude.toStringAsFixed(5)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _TelemetryMetric(
                  label: 'SPEED',
                  value: latest != null
                      ? '${latest.speedKmh.toStringAsFixed(1)} km/h'
                      : '--',
                  icon: Icons.speed_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TelemetryMetric(
                  label: 'HEADING',
                  value: latest != null
                      ? '${latest.heading.toStringAsFixed(0)}° ${_compassDirection(latest.heading)}'
                      : '--',
                  icon: Icons.explore_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TelemetryMetric(
                  label: 'ACCURACY',
                  value: latest != null
                      ? '±${latest.accuracyMeters.toStringAsFixed(1)} m'
                      : '--',
                  icon: Icons.gps_fixed_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              key: const Key('toggle_tracking_button'),
              onPressed: widget.onToggleTracking,
              style: FilledButton.styleFrom(
                backgroundColor:
                    widget.isTracking ? AppColors.rose : AppColors.emerald,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: Icon(
                widget.isTracking
                    ? Icons.stop_circle_outlined
                    : Icons.play_arrow_rounded,
                size: 22,
              ),
              label: Text(
                widget.isTracking ? 'Stop Tracking' : 'Start Tracking',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LivePulseIndicator extends StatelessWidget {
  const _LivePulseIndicator({
    required this.isTracking,
    required this.animation,
  });

  final bool isTracking;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final glowAlpha = isTracking ? 0.25 + (animation.value * 0.4) : 0.0;
        return Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (isTracking ? AppColors.emerald : AppColors.slateMuted)
                .withValues(alpha: 0.16),
            boxShadow: isTracking
                ? [
                    BoxShadow(
                      color: AppColors.emerald.withValues(alpha: glowAlpha),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isTracking ? AppColors.emerald : AppColors.slateMuted,
            ),
          ),
        );
      },
    );
  }
}

class _ConnectivityPill extends StatelessWidget {
  const _ConnectivityPill({
    required this.isOnline,
    required this.isSyncing,
  });

  final bool isOnline;
  final bool isSyncing;

  @override
  Widget build(BuildContext context) {
    final color = isOnline ? AppColors.emerald : AppColors.amber;
    final label = isSyncing
        ? 'Syncing'
        : (isOnline ? 'Online' : 'Offline');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSyncing)
            SizedBox(
              width: 11,
              height: 11,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            )
          else
            Icon(
              isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              size: 13,
              color: color,
            ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryMetric extends StatelessWidget {
  const _TelemetryMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: AppColors.cyan),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.56),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniRoutePainter extends CustomPainter {
  _MiniRoutePainter({
    required this.records,
    required this.isTracking,
  });

  final List<LocationRecord> records;
  final bool isTracking;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle radar grid background
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    for (double x = 24; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 22; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (records.isEmpty) return;

    // Reverse so oldest -> newest
    final ordered = records.reversed.toList();

    double minLat = ordered.first.latitude;
    double maxLat = ordered.first.latitude;
    double minLng = ordered.first.longitude;
    double maxLng = ordered.first.longitude;

    for (final r in ordered) {
      minLat = math.min(minLat, r.latitude);
      maxLat = math.max(maxLat, r.latitude);
      minLng = math.min(minLng, r.longitude);
      maxLng = math.max(maxLng, r.longitude);
    }

    final latSpan = math.max(maxLat - minLat, 0.002);
    final lngSpan = math.max(maxLng - minLng, 0.002);
    const padX = 22.0;
    const padY = 18.0;

    Offset toPoint(LocationRecord r) {
      final nx = (r.longitude - minLng) / lngSpan;
      final ny = 1.0 - ((r.latitude - minLat) / latSpan);
      return Offset(
        padX + nx * (size.width - padX * 2),
        padY + ny * (size.height - padY * 2),
      );
    }

    final points = ordered.map(toPoint).toList();

    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }

      final linePaint = Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.cyan, AppColors.emerald],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      canvas.drawPath(path, linePaint);
    }

    // Draw breadcrumb dots
    for (int i = 0; i < points.length - 1; i++) {
      final record = ordered[i];
      final dotColor = switch (record.syncStatus) {
        SyncStatus.synced => AppColors.emerald,
        SyncStatus.failed => AppColors.rose,
        _ => AppColors.amber,
      };
      canvas.drawCircle(
        points[i],
        2.8,
        Paint()..color = dotColor.withValues(alpha: 0.75),
      );
    }

    // Highlight latest position
    final latestPoint = points.last;
    canvas.drawCircle(
      latestPoint,
      9,
      Paint()
        ..color = (isTracking ? AppColors.emerald : AppColors.cyan)
            .withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      latestPoint,
      4.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      latestPoint,
      2.6,
      Paint()..color = isTracking ? AppColors.emerald : AppColors.cyan,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniRoutePainter oldDelegate) {
    return oldDelegate.records != records ||
        oldDelegate.isTracking != isTracking;
  }
}
