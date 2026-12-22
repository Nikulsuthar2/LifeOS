import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../../shared/widgets/app_modules_drawer.dart';
import '../../../shared/widgets/main_tab_app_bar.dart';
import '../providers/knowledge_hub_provider.dart';
import '../widgets/active_zone_view.dart';
import '../widgets/archive_zone_view.dart';
import '../widgets/finish_season_sheet.dart';
import '../widgets/inbox_zone_view.dart';
import '../widgets/notes_journal_view.dart';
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
  bool _showArchive = false;
  bool _showSeasonPrompt = false;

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
    final onPrimary = Theme.of(context).colorScheme.onPrimary;

    final seasonAsync = ref.watch(activeSeasonProvider);
    final inboxCount = ref.watch(inboxHubItemsProvider).value?.length ?? 0;
    final activeCount = ref.watch(activeHubItemsProvider).value?.length ?? 0;
    final waitingCount = ref.watch(waitingRoomHubItemsProvider).value?.length ?? 0;

    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      backgroundColor: bg,
      drawer: const AppModulesDrawer(),
      appBar: MainTabAppBar(
        title: 'Hub',
        actions: [
          IconButton(
            key: const Key('hub_archive_filter_btn'),
            tooltip: _showArchive ? 'Back to Zones' : 'View Archive',
            icon: Icon(
              _showArchive ? Icons.inventory_2_rounded : Icons.inventory_2_outlined,
              color: _showArchive ? primary : textSecondary,
            ),
            onPressed: () => setState(() => _showArchive = !_showArchive),
          ),
          if (seasonAsync.value == null)
            IconButton(
              key: const Key('hub_season_toggle_btn'),
              tooltip: 'Toggle Season',
              icon: Icon(
                Icons.calendar_view_week_outlined,
                color: _showSeasonPrompt ? primary : textSecondary,
              ),
              onPressed: () => setState(() => _showSeasonPrompt = !_showSeasonPrompt),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // 1. Optional Seasons Header (hidden by default unless active or toggled)
          seasonAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (season) {
              if (season == null && !_showSeasonPrompt) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
                child: _buildSeasonHeader(context, season, primary, onPrimary, isDark),
              );
            },
          ),

          if (_showArchive) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xs),
              child: Row(
                children: [
                  Icon(Icons.inventory_2_rounded, size: 16, color: primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Archive Filter Active',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _showArchive = false),
                    child: const Text('Back to Zones'),
                  ),
                ],
              ),
            ),
            const Expanded(child: ArchiveZoneView()),
          ] else ...[
            // 2. 4-Zone + Notes & Journal Segmented Control
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated,
                borderRadius: BorderRadius.circular(AppRadius.inner),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(AppRadius.inner - 2),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                labelColor: textPrimary,
                unselectedLabelColor: textSecondary,
                labelStyle: AppTypography.caption(color: textPrimary).copyWith(fontWeight: FontWeight.w600),
                unselectedLabelStyle: AppTypography.caption(color: textSecondary),
                padding: const EdgeInsets.all(4),
                tabs: [
                  Tab(text: inboxCount > 0 ? '00 Inbox ($inboxCount)' : '00 Inbox'),
                  Tab(text: '01 Active ($activeCount)'),
                  Tab(text: waitingCount > 0 ? '02 Waiting ($waitingCount)' : '02 Waiting'),
                  const Tab(text: '03 Vault'),
                  const Tab(text: 'Notes & Journal'),
                ],
              ),
            ),

            const SizedBox(height: 6),

            // 3. Zone & Notes/Journal Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  InboxZoneView(),
                  ActiveZoneView(),
                  WaitingRoomView(),
                  VaultZoneView(),
                  NotesJournalView(),
                ],
              ),
            ),
          ],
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
      return AppCard(
        child: Row(
          children: [
            Icon(Icons.calendar_view_week_rounded, color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No Active Season', style: AppTypography.body(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary).copyWith(fontWeight: FontWeight.w600)),
                  Text('Set a 2–4 week focus window to anchor Active work.', style: AppTypography.caption(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => SeasonEditorSheet.show(context),
              child: const Text('Start'),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
                ),
                child: Text(
                  '${season.daysRemaining}d left',
                  style: AppTypography.tabular(AppTypography.caption(color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  season.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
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
                child: const Text('Finish', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${DateFormat('MMM d').format(season.startDate)} – ${DateFormat('MMM d').format(season.endDate)}',
            style: AppTypography.caption(color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption(color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
