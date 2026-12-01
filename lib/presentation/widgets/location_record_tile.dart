import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/location_record.dart';
import '../theme/app_theme.dart';

class LocationRecordTile extends StatelessWidget {
  const LocationRecordTile({
    super.key,
    required this.record,
  });

  final LocationRecord record;

  static final DateFormat _timeFormat = DateFormat('HH:mm:ss • dd MMM');

  Color _statusColor(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return AppColors.emerald;
      case SyncStatus.pending:
        return AppColors.amber;
      case SyncStatus.syncing:
        return AppColors.cyan;
      case SyncStatus.failed:
        return AppColors.rose;
    }
  }

  IconData _statusIcon(SyncStatus status) {
    switch (status) {
      case SyncStatus.synced:
        return Icons.check_circle_rounded;
      case SyncStatus.pending:
        return Icons.schedule_rounded;
      case SyncStatus.syncing:
        return Icons.sync_rounded;
      case SyncStatus.failed:
        return Icons.error_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(record.syncStatus);
    final statusText = record.syncStatus == SyncStatus.failed
        ? 'Failed (${record.retryCount}/${AppConstants.maxRetryAttempts})'
        : record.syncStatus.label;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: record.syncStatus == SyncStatus.failed
              ? AppColors.rose.withValues(alpha: 0.35)
              : AppColors.borderLight,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: record.syncStatus == SyncStatus.syncing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: statusColor,
                        ),
                      )
                    : Icon(
                        _statusIcon(record.syncStatus),
                        size: 19,
                        color: statusColor,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.latitude.toStringAsFixed(6)}, ${record.longitude.toStringAsFixed(6)}',
                      style: const TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_timeFormat.format(record.recordedAt)}  •  ${record.speedKmh.toStringAsFixed(1)} km/h  •  ±${record.accuracyMeters.toStringAsFixed(1)}m',
                      style: const TextStyle(
                        color: AppColors.slateMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  'ID: ${record.shortId}',
                  style: const TextStyle(
                    color: AppColors.slateMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (record.syncedAt != null)
                Text(
                  'Synced ${_timeFormat.format(record.syncedAt!.toLocal())}',
                  style: const TextStyle(
                    color: AppColors.emeraldDark,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
          if (record.lastError != null && record.lastError!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.rose.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                record.lastError!,
                style: const TextStyle(
                  color: AppColors.rose,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
