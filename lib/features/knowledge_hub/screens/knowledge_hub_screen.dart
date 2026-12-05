import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../providers/knowledge_hub_provider.dart';
import '../widgets/active_zone_view.dart';
import '../widgets/archive_zone_view.dart';
import '../widgets/finish_season_sheet.dart';
import '../widgets/inbox_zone_view.dart';
import '../widgets/quick_capture_hub_sheet.dart';
import '../widgets/season_editor_sheet.dart';
import '../widgets/vault_zone_view.dart';
import '../widgets/waiting_room_view.dart';

/// 3-Zone Knowledge & Project Hub:
/// Separates collecting (00 Inbox, 03 Vault) from building (01 Active, 02 Waiting Room)
/// anchored by a 2–4 week Season focus window.
class KnowledgeHubScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const KnowledgeHubScreen({super.key, this.initialTabIndex = 1});

  static Future<void> open(BuildContext context, {int initialTabIndex = 1}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => KnowledgeHubScreen(initialTabIndex: initialTabIndex),
      ),
    );
  }

  @override
  ConsumerState<KnowledgeHubScreen> createState() => _KnowledgeHubScreenState();
}

class _KnowledgeHubScreenState extends ConsumerState<KnowledgeHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    final seasonAsync = ref.watch(activeSeasonProvider);
    final inboxCount = ref.watch(inboxHubItemsProvider).value?.length ?? 0;
    final activeCount = ref.watch(activeHubItemsProvider).value?.length ?? 0;
    final waitingCount = ref.watch(waitingRoomHubItemsProvider).value?.length ?? 0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Knowledge & Project Hub'),
        actions: [
          TextButton.icon(
            onPressed: () => QuickCaptureHubSheet.show(context),
            icon: Icon(Icons.bolt_rounded, size: 18, color: primary),
            label: Text(
              'Capture',
              style: TextStyle(fontWeight: FontWeight.w700, color: primary),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => QuickCaptureHubSheet.show(context),
        backgroundColor: primary,
        foregroundColor: onPrimary,
        icon: Icon(Icons.add_rounded, color: onPrimary),
        label: Text(
          '5s Capture',
          style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary),
        ),
      ),
      body: Column(
        children: [
          // 1. Seasons Header (2–4 Week Focus Window)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
            child: seasonAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (season) => _buildSeasonHeader(context, season, primary, onPrimary, isDark),
            ),
          ),

          // 2. 5-Zone Tab Bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF161618) : const Color(0xFFF4F4F6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(10),
              ),
              labelColor: onPrimary,
              unselectedLabelColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              padding: const EdgeInsets.all(4),
              tabs: [
                Tab(text: inboxCount > 0 ? '00 Inbox ($inboxCount)' : '00 Inbox'),
                Tab(text: '01 Active ($activeCount)'),
                Tab(text: waitingCount > 0 ? '02 Waiting ($waitingCount)' : '02 Waiting'),
                const Tab(text: '03 Vault'),
                const Tab(text: '04 Archive'),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // 3. Zone Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: const [
                InboxZoneView(),
                ActiveZoneView(),
                WaitingRoomView(),
                VaultZoneView(),
                ArchiveZoneView(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeasonHeader(
    BuildContext context,
    HubSeason? season,
    Color primary,
    Color onPrimary,
    bool isDark,
  ) {
    if (season == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161618) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_view_week_rounded, color: primary),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No Active Season', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  Text('Set a 2–4 week focus window to anchor Active work.', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => SeasonEditorSheet.show(context),
              style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: onPrimary),
              child: Text('Start Season', style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary)),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161618) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${season.daysRemaining}d left',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: primary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  season.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit Season',
                onPressed: () => SeasonEditorSheet.show(context, existingSeason: season),
              ),
              TextButton(
                onPressed: () => FinishSeasonSheet.show(context, season),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Finish', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${DateFormat('MMM d').format(season.startDate)} – ${DateFormat('MMM d').format(season.endDate)}',
            style: TextStyle(
              fontSize: 11.5,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildFocusPill(
                label: 'Main: ${season.mainFocus}',
                icon: Icons.bolt_rounded,
                color: primary,
                isDark: isDark,
              ),
              _buildFocusPill(
                label: 'Side: ${season.sideActivity}',
                icon: Icons.spa_rounded,
                color: AppColors.success,
                isDark: isDark,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFocusPill({
    required String label,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
