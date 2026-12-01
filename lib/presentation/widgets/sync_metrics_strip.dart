import 'package:flutter/material.dart';

import '../cubit/tracking_state.dart';
import '../theme/app_theme.dart';

class SyncMetricsStrip extends StatelessWidget {
  const SyncMetricsStrip({
    super.key,
    required this.totalCount,
    required this.syncedCount,
    required this.pendingCount,
    required this.failedCount,
    required this.serverStoredCount,
    required this.selectedFilter,
    required this.isOnline,
    required this.isSyncing,
    required this.onSelectFilter,
    required this.onManualSync,
  });

  final int totalCount;
  final int syncedCount;
  final int pendingCount;
  final int failedCount;
  final int serverStoredCount;
  final RecordFilter selectedFilter;
  final bool isOnline;
  final bool isSyncing;
  final ValueChanged<RecordFilter> onSelectFilter;
  final VoidCallback onManualSync;

  @override
  Widget build(BuildContext context) {
    final unsyncedCount = pendingCount + failedCount;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'Total',
                count: totalCount,
                color: AppColors.navyDark,
                isSelected: selectedFilter == RecordFilter.all,
                onTap: () => onSelectFilter(RecordFilter.all),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Synced',
                count: syncedCount,
                color: AppColors.emerald,
                isSelected: selectedFilter == RecordFilter.synced,
                onTap: () => onSelectFilter(RecordFilter.synced),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Pending',
                count: pendingCount,
                color: AppColors.amber,
                isSelected: selectedFilter == RecordFilter.pending,
                onTap: () => onSelectFilter(RecordFilter.pending),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricTile(
                label: 'Failed',
                count: failedCount,
                color: AppColors.rose,
                isSelected: selectedFilter == RecordFilter.failed,
                onTap: () => onSelectFilter(RecordFilter.failed),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Icon(
                unsyncedCount == 0
                    ? Icons.cloud_done_rounded
                    : Icons.cloud_upload_outlined,
                size: 18,
                color: unsyncedCount == 0
                    ? AppColors.emerald
                    : (isOnline ? AppColors.cyan : AppColors.amber),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unsyncedCount == 0
                          ? 'All records synchronized'
                          : '$unsyncedCount record(s) waiting to sync',
                      style: const TextStyle(
                        color: AppColors.navyDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Uploaded to server: $serverStoredCount',
                      style: const TextStyle(
                        color: AppColors.slateMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                key: const Key('sync_now_button'),
                onPressed: isSyncing ? null : onManualSync,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald.withValues(alpha: 0.12),
                  foregroundColor: AppColors.emeraldDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                icon: isSyncing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.emeraldDark,
                        ),
                      )
                    : const Icon(Icons.sync_rounded, size: 16),
                label: Text(
                  isSyncing ? 'Syncing' : 'Sync Now',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.count,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.10) : AppColors.cardBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? color : AppColors.borderLight,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : AppColors.slateMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
