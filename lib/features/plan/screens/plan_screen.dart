import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../../shared/widgets/app_modules_drawer.dart';
import '../../../shared/widgets/main_tab_app_bar.dart';
import '../../goals/providers/goal_provider.dart';
import '../../goals/screens/goals_screen.dart';
import '../../learning/screens/roadmap_detail_screen.dart';
import '../../learning/screens/roadmaps_screen.dart';
import '../../projects/screens/projects_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../../wheel_of_life/models/wheel_of_life.dart';
import '../../wheel_of_life/providers/wheel_of_life_provider.dart';
import '../../wheel_of_life/screens/wheel_of_life_screen.dart';
import '../../wheel_of_life/widgets/wheel_of_life_chart.dart';
import '../providers/plan_provider.dart';

/// shadcn / iOS-style Plan Screen:
/// Displays Goal -> Milestone -> Project -> Learning Roadmap -> Task as one nested tree,
/// plus expandable Projects (linking to ProjectDetailScreen) and Roadmaps with circular progress.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final Set<String> _expandedGoalIds = {};
  final Set<String> _expandedProjectIds = {};

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;

    final hierarchyAsync = ref.watch(planHierarchyProvider);

    return Scaffold(
      backgroundColor: bg,
      drawer: const AppModulesDrawer(),
      appBar: MainTabAppBar(
        title: 'Plan',
        actions: [
          IconButton(
            tooltip: 'Goals',
            icon: Icon(Icons.flag_outlined, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GoalsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Projects',
            icon: Icon(Icons.layers_outlined, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProjectsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Roadmaps',
            icon: Icon(Icons.route_rounded, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RoadmapsScreen()),
            ),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (hierarchyAsync.hasError && !hierarchyAsync.hasValue) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              message: 'Could not load your plan.',
              actionLabel: 'Retry',
              onAction: () => LifeOsSync.invalidatePlan(ref),
            );
          }
          if (!hierarchyAsync.hasValue) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = hierarchyAsync.requireValue;
          final filteredNodes = data.goalNodes;

          final totalProjects = data.allProjects.length;
          final totalRoadmaps = data.allRoadmaps.length;

          final completeBg = AppColors.success.withValues(alpha: isDark ? 0.18 : 0.12);
          final completeBorder = AppColors.success.withValues(alpha: 0.45);
          final completeText = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

          return RefreshIndicator(
            color: primary,
            onRefresh: () async => LifeOsSync.invalidatePlan(ref),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                110,
              ),
              children: [
                // 1. Compact Summary Row (Goals / Projects / Roadmaps)
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.lg),
                  child: Row(
                    children: [
                      _SummaryCountCell(
                        icon: Icons.flag_outlined,
                        label: 'Goals',
                        count: data.goalNodes.length,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const GoalsScreen()),
                        ),
                      ),
                      Container(width: 1, height: 28, color: border),
                      _SummaryCountCell(
                        icon: Icons.layers_outlined,
                        label: 'Projects',
                        count: totalProjects,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                        ),
                      ),
                      Container(width: 1, height: 28, color: border),
                      _SummaryCountCell(
                        icon: Icons.route_rounded,
                        label: 'Roadmaps',
                        count: totalRoadmaps,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RoadmapsScreen()),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.md),

                // 2. Current Wheel of Life Card (no history clutter on Plan)
                Builder(
                  builder: (context) {
                    final latestWheel = ref.watch(latestWheelSnapshotProvider).value;
                    final displayWheel = latestWheel ??
                        WheelSnapshot.initial(
                          dateStr: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                        );

                    return AppCard(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WheelOfLifeScreen()),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          WheelOfLifeChart(
                            snapshot: displayWheel,
                            size: 96,
                            compact: true,
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Wheel of Life',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.title(color: textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: elevated,
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                        border: Border.all(color: border),
                                      ),
                                      child: Text(
                                        '${displayWheel.averageScore.toStringAsFixed(1)}/10',
                                        style: AppTypography.tabular(
                                          AppTypography.caption(color: textPrimary)
                                              .copyWith(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  latestWheel == null
                                      ? 'Rate Work, Health & Relationships'
                                      : 'Lowest: ${displayWheel.lowestArea.label} (${displayWheel.scoreFor(displayWheel.lowestArea)}/10)',
                                  style: AppTypography.caption(color: textSecondary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Work ${displayWheel.averageForPillar(WheelPillar.work).toStringAsFixed(1)} · '
                                  'Health ${displayWheel.averageForPillar(WheelPillar.health).toStringAsFixed(1)} · '
                                  'Rel ${displayWheel.averageForPillar(WheelPillar.relationship).toStringAsFixed(1)}',
                                  style: AppTypography.caption(color: textMuted)
                                      .copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: AppSpacing.lg),
                SectionHeader(
                  title: 'Goals',
                  actionLabel: 'Manage',
                  onActionTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GoalsScreen()),
                  ),
                ),

                if (filteredNodes.isEmpty)
                  AppCard(
                    child: AppEmptyState(
                      icon: Icons.flag_outlined,
                      message: 'No goals yet. Set a direction to link projects and roadmaps.',
                      actionLabel: 'Create your first goal',
                      onAction: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const GoalsScreen()),
                      ),
                    ),
                  )
                else
                  ...filteredNodes.map((node) {
                    final goal = node.goal;
                    final isExpanded = _expandedGoalIds.contains(goal.id);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                      child: AppCard(
                        key: Key('plan_goal_card_${goal.id}'),
                        onTap: () {
                          setState(() {
                            if (isExpanded) {
                              _expandedGoalIds.remove(goal.id);
                            } else {
                              _expandedGoalIds.add(goal.id);
                            }
                          });
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Title-first Goal Header
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(Icons.flag_outlined, size: 17, color: primary),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    goal.title,
                                    style: AppTypography.title(color: textPrimary),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Builder(
                                  builder: (context) {
                                    final isGoalComplete =
                                        node.totalCount > 0 && node.completedCount == node.totalCount;
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isGoalComplete ? completeBg : elevated,
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                        border: Border.all(
                                          color: isGoalComplete ? completeBorder : border,
                                        ),
                                      ),
                                      child: Text(
                                        '${node.completedCount}/${node.totalCount}',
                                        key: Key('plan_goal_count_${goal.id}'),
                                        style: AppTypography.tabular(
                                          AppTypography.caption(
                                            color: isGoalComplete ? completeText : textPrimary,
                                          ).copyWith(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                  size: 20,
                                  color: textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: elevated,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: border),
                                  ),
                                  child: Text(
                                    goal.category,
                                    style: AppTypography.caption(color: textSecondary).copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (goal.targetDate != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.calendar_today_outlined,
                                        size: 12,
                                        color: textMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        DateFormat('MMM d, yyyy').format(goal.targetDate!),
                                        style: AppTypography.caption(color: textSecondary).copyWith(
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            if (goal.description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                goal.description,
                                maxLines: isExpanded ? 3 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption(color: textMuted),
                              ),
                            ],

                            if (node.allSkillTags.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: node.allSkillTags
                                    .map(
                                      (tag) => Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: elevated,
                                          borderRadius: BorderRadius.circular(AppRadius.pill),
                                          border: Border.all(color: border),
                                        ),
                                        child: Text(tag, style: AppTypography.caption(color: textSecondary)),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),

                            // Progress Bar
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: node.progress,
                                minHeight: 4,
                                backgroundColor: border,
                                valueColor: AlwaysStoppedAnimation<Color>(primary),
                              ),
                            ),

                            // Expanded Goal Sub-groups (cleanly separated inset boxes)
                            if (isExpanded) ...[
                              const SizedBox(height: AppSpacing.md),
                              if (goal.milestones.isNotEmpty) ...[
                                _GoalSubGroupCard(
                                  icon: Icons.check_circle_outline_rounded,
                                  title: 'Milestones',
                                  trailingCount:
                                      '${goal.milestones.where((m) => m.isCompleted).length}/${goal.milestones.length}',
                                  elevated: elevated,
                                  border: border,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                  children: goal.milestones
                                      .map(
                                        (m) => InkWell(
                                          onTap: () async {
                                            await ref
                                                .read(goalRepositoryProvider)
                                                .toggleMilestone(m.id, !m.isCompleted);
                                            LifeOsSync.invalidatePlan(ref);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  m.isCompleted
                                                      ? Icons.check_circle_rounded
                                                      : Icons.radio_button_unchecked_rounded,
                                                  size: 18,
                                                  color: m.isCompleted ? AppColors.success : primary,
                                                ),
                                                const SizedBox(width: AppSpacing.md),
                                                Expanded(
                                                  child: Text(
                                                    m.title,
                                                    style: AppTypography.body(color: textPrimary).copyWith(
                                                      decoration:
                                                          m.isCompleted ? TextDecoration.lineThrough : null,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              if (node.projects.isNotEmpty) ...[
                                _GoalSubGroupCard(
                                  icon: Icons.layers_outlined,
                                  title: 'Projects',
                                  trailingCount: '${node.projects.length}',
                                  elevated: elevated,
                                  border: border,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                  children: node.projects
                                      .map(
                                        (p) => InkWell(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ProjectDetailScreen(projectId: p.id),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Row(
                                              children: [
                                                Icon(Icons.layers_outlined, size: 17, color: AppCategory.work.color),
                                                const SizedBox(width: AppSpacing.md),
                                                Expanded(
                                                  child: Text(p.title, style: AppTypography.body(color: textPrimary)),
                                                ),
                                                Text(
                                                  '${(p.progressPercentage * 100).round()}%',
                                                  style: AppTypography.tabular(
                                                    AppTypography.caption(color: textSecondary),
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(Icons.chevron_right_rounded, size: 16, color: textMuted),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              if (node.roadmaps.isNotEmpty) ...[
                                _GoalSubGroupCard(
                                  icon: Icons.route_rounded,
                                  title: 'Roadmaps',
                                  trailingCount: '${node.roadmaps.length}',
                                  elevated: elevated,
                                  border: border,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                  children: node.roadmaps
                                      .map(
                                        (r) => InkWell(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => RoadmapDetailScreen(initialRoadmap: r),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.route_rounded,
                                                  size: 17,
                                                  color: AppCategory.learning.color,
                                                ),
                                                const SizedBox(width: AppSpacing.md),
                                                Expanded(
                                                  child: Text(r.title, style: AppTypography.body(color: textPrimary)),
                                                ),
                                                Text(
                                                  r.totalTopicsCount > 0
                                                      ? '${r.completedTopicsCount}/${r.totalTopicsCount}'
                                                      : 'Start',
                                                  style: AppTypography.tabular(
                                                    AppTypography.caption(color: textSecondary),
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(Icons.chevron_right_rounded, size: 16, color: textMuted),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              if (node.tasks.isNotEmpty) ...[
                                _GoalSubGroupCard(
                                  icon: Icons.task_alt_rounded,
                                  title: 'Tasks',
                                  trailingCount:
                                      '${node.tasks.where((t) => t.isCompleted).length}/${node.tasks.length}',
                                  elevated: elevated,
                                  border: border,
                                  textPrimary: textPrimary,
                                  textSecondary: textSecondary,
                                  children: node.tasks
                                      .map(
                                        (t) => InkWell(
                                          key: Key('plan_task_toggle_${t.id}'),
                                          onTap: () async {
                                            await ref
                                                .read(taskRepositoryProvider)
                                                .toggleTaskCompletion(t.id, !t.isCompleted);
                                            LifeOsSync.invalidateTasks(ref);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 6),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  t.isCompleted
                                                      ? Icons.check_box_rounded
                                                      : Icons.check_box_outline_blank_rounded,
                                                  size: 18,
                                                  color: t.isCompleted ? primary : textSecondary,
                                                ),
                                                const SizedBox(width: AppSpacing.md),
                                                Expanded(
                                                  child: Text(
                                                    t.title,
                                                    style: AppTypography.body(color: textPrimary).copyWith(
                                                      decoration:
                                                          t.isCompleted ? TextDecoration.lineThrough : null,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    );
                  }),

                // 3. Projects Section (Expandable + Opens ProjectDetailScreen)
                if (data.allProjects.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(
                    title: 'Projects',
                    actionLabel: 'All',
                    onActionTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProjectsScreen()),
                    ),
                  ),
                  ...data.allProjects.map((project) {
                    final isProjExpanded = _expandedProjectIds.contains(project.id);
                    final inProgressCount = project.features.where((f) => f.status == 'in_progress').length;
                    final doneCount = project.features.where((f) => f.status == 'done').length;
                    final totalCount = project.features.length;
                    final pct = (project.progressPercentage * 100).round();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                      child: AppCard(
                        onTap: () {
                          setState(() {
                            if (isProjExpanded) {
                              _expandedProjectIds.remove(project.id);
                            } else {
                              _expandedProjectIds.add(project.id);
                            }
                          });
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.layers_outlined, size: 18, color: AppCategory.work.color),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        project.title,
                                        style: AppTypography.body(color: textPrimary).copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        totalCount > 0
                                            ? '$doneCount/$totalCount done · $inProgressCount in progress'
                                            : 'Status: ${project.status}',
                                        style: AppTypography.caption(color: textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: pct == 100 ? completeBg : elevated,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(
                                      color: pct == 100 ? completeBorder : border,
                                    ),
                                  ),
                                  child: Text(
                                    '$pct%',
                                    style: AppTypography.tabular(
                                      AppTypography.caption(
                                        color: pct == 100 ? completeText : textPrimary,
                                      ).copyWith(fontWeight: pct == 100 ? FontWeight.w600 : FontWeight.w500),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isProjExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                  size: 20,
                                  color: textSecondary,
                                ),
                              ],
                            ),
                            if (isProjExpanded) ...[
                              const SizedBox(height: AppSpacing.md),
                              if (project.description.isNotEmpty) ...[
                                Text(project.description, style: AppTypography.caption(color: textSecondary)),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              if (project.features.isNotEmpty) ...[
                                ...project.features.take(4).map(
                                      (f) => Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: f.status == 'done'
                                                    ? AppColors.success
                                                    : (f.status == 'in_progress'
                                                        ? AppColors.warning
                                                        : textMuted),
                                              ),
                                            ),
                                            const SizedBox(width: AppSpacing.sm),
                                            Expanded(
                                              child: Text(f.title, style: AppTypography.caption(color: textPrimary)),
                                            ),
                                            Text(
                                              f.status.replaceAll('_', ' '),
                                              style: AppTypography.caption(color: textMuted),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProjectDetailScreen(projectId: project.id),
                                    ),
                                  ),
                                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                                  label: const Text('Open Project'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],

                // 4. All Learning Roadmaps (Circular Progress + 1/2 Stat)
                if (data.allRoadmaps.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(
                    title: 'Roadmaps',
                    actionLabel: 'All',
                    onActionTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RoadmapsScreen()),
                    ),
                  ),
                  ...data.allRoadmaps.map((roadmap) {
                    final total = roadmap.totalTopicsCount;
                    final done = roadmap.completedTopicsCount;
                    final ratio = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
                    final isRoadmapComplete = total > 0 && done == total;
                    final ringColor = isRoadmapComplete ? AppColors.success : AppCategory.learning.color;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                      child: AppCard(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RoadmapDetailScreen(initialRoadmap: roadmap),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    value: ratio,
                                    strokeWidth: 3,
                                    backgroundColor: border,
                                    valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                                  ),
                                  Icon(
                                    Icons.route_rounded,
                                    size: 13,
                                    color: ringColor,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    roadmap.title,
                                    style: AppTypography.body(color: textPrimary).copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${roadmap.category} · ${roadmap.stages.length} stage${roadmap.stages.length == 1 ? '' : 's'}',
                                    style: AppTypography.caption(color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isRoadmapComplete ? completeBg : elevated,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(
                                  color: isRoadmapComplete ? completeBorder : border,
                                ),
                              ),
                              child: Text(
                                total > 0 ? '$done/$total' : 'Start',
                                style: AppTypography.tabular(
                                  AppTypography.caption(
                                    color: isRoadmapComplete ? completeText : textPrimary,
                                  ).copyWith(fontWeight: isRoadmapComplete ? FontWeight.w600 : FontWeight.w500),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, size: 18, color: textSecondary),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GoalSubGroupCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String trailingCount;
  final Color elevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final List<Widget> children;

  const _GoalSubGroupCard({
    required this.icon,
    required this.title,
    required this.trailingCount,
    required this.elevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: elevated,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: textSecondary),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: AppTypography.caption(color: textSecondary).copyWith(
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                trailingCount,
                style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Divider(height: 1, thickness: 1, color: border),
          const SizedBox(height: AppSpacing.xs),
          ...children,
        ],
      ),
    );
  }
}

class _SummaryCountCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  const _SummaryCountCell({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15, color: textSecondary),
                  const SizedBox(width: 5),
                  Text(
                    '$count',
                    style: AppTypography.tabular(AppTypography.title(color: textPrimary)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(label, style: AppTypography.caption(color: textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}
