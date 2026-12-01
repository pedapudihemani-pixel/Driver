import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_constants.dart';
import '../cubit/tracking_cubit.dart';
import '../cubit/tracking_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo_badge.dart';
import '../widgets/location_record_tile.dart';
import '../widgets/sync_metrics_strip.dart';
import '../widgets/tracking_hero_card.dart';

class DriverTrackingScreen extends StatefulWidget {
  const DriverTrackingScreen({super.key});

  @override
  State<DriverTrackingScreen> createState() => _DriverTrackingScreenState();
}

class _DriverTrackingScreenState extends State<DriverTrackingScreen> {
  int _currentTab = 0;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrackingCubit, TrackingState>(
      builder: (context, state) {
        final cubit = context.read<TrackingCubit>();
        final unsyncedCount = state.pendingCount + state.failedCount;

        return Scaffold(
          appBar: _buildAppBar(),
          body: !state.isInitialized
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.tealPrimary,
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: IndexedStack(
                      index: _currentTab,
                      children: [
                        _buildTrackingTab(context, state, cubit),
                        _buildHistoryTab(context, state, cubit),
                      ],
                    ),
                  ),
                ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppColors.cardBg,
              border: Border(
                top: BorderSide(color: AppColors.borderLight),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _currentTab,
              onDestinationSelected: (index) {
                setState(() => _currentTab = index);
              },
              backgroundColor: AppColors.cardBg,
              surfaceTintColor: Colors.transparent,
              indicatorColor: AppColors.tealPrimary.withValues(alpha: 0.14),
              height: 66,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.my_location_outlined),
                  selectedIcon: Icon(
                    Icons.my_location_rounded,
                    color: AppColors.tealPrimary,
                  ),
                  label: 'Track',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: unsyncedCount > 0,
                    backgroundColor: state.failedCount > 0
                        ? AppColors.rose
                        : AppColors.amber,
                    label: Text('$unsyncedCount'),
                    child: const Icon(Icons.history_rounded),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: unsyncedCount > 0,
                    backgroundColor: state.failedCount > 0
                        ? AppColors.rose
                        : AppColors.amber,
                    label: Text('$unsyncedCount'),
                    child: const Icon(
                      Icons.history_rounded,
                      color: AppColors.tealPrimary,
                    ),
                  ),
                  label: 'Locations (${state.totalCount})',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: const AppLogoBadge(size: 34, borderRadius: 6),
          ),
          const SizedBox(width: 11),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                AppConstants.appName,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                AppConstants.appTagline,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.badge_outlined,
                size: 14,
                color: Colors.white,
              ),
              SizedBox(width: 5),
              Text(
                AppConstants.defaultDriverId,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrackingTab(
    BuildContext context,
    TrackingState state,
    TrackingCubit cubit,
  ) {
    final recent = state.records.take(3).toList();

    return RefreshIndicator(
      color: AppColors.tealPrimary,
      onRefresh: cubit.triggerManualSync,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          TrackingHeroCard(
            isTracking: state.isTracking,
            isOnline: state.isOnline,
            isSyncing: state.isSyncing,
            latestRecord: state.latestRecord,
            recentRecords: state.records,
            onToggleTracking: cubit.toggleTracking,
          ),
          if (state.statusMessage != null) ...[
            const SizedBox(height: 12),
            _StatusBanner(
              message: state.statusMessage!,
              isOffline: !state.isOnline,
              hasError: state.failedCount > 0,
            ),
          ],
          const SizedBox(height: 14),
          SyncMetricsStrip(
            totalCount: state.totalCount,
            syncedCount: state.syncedCount,
            pendingCount: state.pendingCount,
            failedCount: state.failedCount,
            serverStoredCount: state.serverStoredCount,
            selectedFilter: state.selectedFilter,
            isOnline: state.isOnline,
            isSyncing: state.isSyncing,
            onSelectFilter: (filter) {
              cubit.selectFilter(filter);
              setState(() => _currentTab = 1);
            },
            onManualSync: cubit.triggerManualSync,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Recent Updates',
                style: TextStyle(
                  color: AppColors.inkPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (state.totalCount > 0)
                TextButton(
                  onPressed: () {
                    cubit.selectFilter(RecordFilter.all);
                    setState(() => _currentTab = 1);
                  },
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.tealPrimary,
                  ),
                  child: const Text('View All'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            _EmptyLocationsCard(
              filter: RecordFilter.all,
              isTracking: state.isTracking,
            )
          else
            ...List.generate(
              recent.length,
              (index) => Padding(
                padding: EdgeInsets.only(
                  bottom: index == recent.length - 1 ? 0 : 10,
                ),
                child: LocationRecordTile(record: recent[index]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(
    BuildContext context,
    TrackingState state,
    TrackingCubit cubit,
  ) {
    final filtered = state.filteredRecords;

    return RefreshIndicator(
      color: AppColors.tealPrimary,
      onRefresh: cubit.triggerManualSync,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SyncMetricsStrip(
                    totalCount: state.totalCount,
                    syncedCount: state.syncedCount,
                    pendingCount: state.pendingCount,
                    failedCount: state.failedCount,
                    serverStoredCount: state.serverStoredCount,
                    selectedFilter: state.selectedFilter,
                    isOnline: state.isOnline,
                    isSyncing: state.isSyncing,
                    onSelectFilter: cubit.selectFilter,
                    onManualSync: cubit.triggerManualSync,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Saved Locations (${filtered.length})',
                        style: const TextStyle(
                          color: AppColors.inkPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      if (state.syncedCount > 0)
                        TextButton(
                          onPressed: cubit.clearSyncedRecords,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.slateMuted,
                          ),
                          child: const Text('Clear Synced'),
                        ),
                      if (state.totalCount > 0)
                        TextButton(
                          onPressed: () => _confirmResetAll(context, cubit),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            foregroundColor: AppColors.rose,
                          ),
                          child: const Text('Reset'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (filtered.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              sliver: SliverToBoxAdapter(
                child: _EmptyLocationsCard(
                  filter: state.selectedFilter,
                  isTracking: state.isTracking,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) =>
                    LocationRecordTile(record: filtered[index]),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmResetAll(
    BuildContext context,
    TrackingCubit cubit,
  ) async {
    final total = cubit.state.totalCount;
    final unsynced = cubit.state.pendingCount + cubit.state.failedCount;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navyDark.withValues(alpha: 0.45),
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: AppColors.borderLight),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.rose.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.rose,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reset Local Storage',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'This action cannot be undone',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'All saved location records on this device will be permanently deleted.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.inkPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.rose.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.rose.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppColors.rose,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          unsynced > 0
                              ? '$total record(s) will be removed, including $unsynced unsynced offline record(s).'
                              : '$total saved location record(s) will be removed.',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.rose,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.inkPrimary,
                          side: const BorderSide(color: AppColors.borderLight),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.rose,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: const Text(
                          'Reset Storage',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmed == true) {
      await cubit.clearAllRecords();
    }
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.isOffline,
    required this.hasError,
  });

  final String message;
  final bool isOffline;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final Color accent = isOffline
        ? AppColors.amber
        : (hasError ? AppColors.rose : AppColors.emeraldDark);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isOffline
                ? Icons.cloud_off_rounded
                : (hasError
                    ? Icons.warning_amber_rounded
                    : Icons.info_outline_rounded),
            size: 16,
            color: accent,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyLocationsCard extends StatelessWidget {
  const _EmptyLocationsCard({
    required this.filter,
    required this.isTracking,
  });

  final RecordFilter filter;
  final bool isTracking;

  @override
  Widget build(BuildContext context) {
    final title = filter == RecordFilter.all
        ? (isTracking ? 'Acquiring GPS signal...' : 'No saved locations yet')
        : 'No ${filter.label.toLowerCase()} records';
    final subtitle = filter == RecordFilter.all
        ? 'Tap "Start Tracking" to begin recording and syncing driver coordinates.'
        : 'No records currently match this sync status.';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.scaffoldBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_searching_rounded,
              color: AppColors.slateMuted,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.navyDark,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.slateMuted,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
