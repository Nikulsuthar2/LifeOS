import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../../shared/widgets/app_modules_drawer.dart';
import '../../goals/providers/goal_provider.dart';
import '../../goals/screens/goals_screen.dart';
import '../../learning/screens/roadmap_detail_screen.dart';
import '../../learning/screens/roadmaps_screen.dart';
import '../../projects/screens/projects_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../providers/plan_provider.dart';

/// shadcn / iOS-style Plan Screen:
/// Displays Goal -> Milestone -> Project -> Learning Roadmap -> Task as one nested tree,
/// with Polymath Skill tags folded in as filterable chips.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final Set<String> _expandedGoalIds = {};

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final hierarchyAsync = ref.watch(planHierarchyProvider);
    final selectedSkillTag = ref.watch(selectedPlanSkillTagProvider);

    return Scaffold(
      backgroundColor: bg,
      drawer: const AppModulesDrawer(),
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Modules',
            icon: Icon(Icons.menu_rounded, color: textSecondary),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text('Plan', style: AppTypography.display(color: textPrimary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen())),
            child: Text('Manage', style: AppTypography.caption(color: primary)),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: hierarchyAsync.when(
        data: (data) {
          final filteredNodes = selectedSkillTag == null
              ? data.goalNodes
              : data.goalNodes.where((n) => n.allSkillTags.contains(selectedSkillTag)).toList();

          final totalProjects =
              data.goalNodes.fold<int>(0, (s, n) => s + n.projects.length) + data.unlinkedProjects.length;
          final totalRoadmaps =
              data.goalNodes.fold<int>(0, (s, n) => s + n.roadmaps.length) + data.unlinkedRoadmaps.length;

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
                        label: 'Goals',
                        count: data.goalNodes.length,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen())),
                      ),
                      Container(width: 1, height: 28, color: border),
                      _SummaryCountCell(
                        label: 'Projects',
                        count: totalProjects,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProjectsScreen())),
                      ),
                      Container(width: 1, height: 28, color: border),
                      _SummaryCountCell(
                        label: 'Roadmaps',
                        count: totalRoadmaps,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoadmapsScreen())),
                      ),
                    ],
                  ),
                ),

                // 2. Skill Filter Strip
                if (data.skillTags.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppFilterChipRow(
                    children: [
                      AppFilterChip(
                        key: const Key('plan_skill_all'),
                        label: 'All Skills',
                        selected: selectedSkillTag == null,
                        onTap: () => ref.read(selectedPlanSkillTagProvider.notifier).setTag(null),
                      ),
                      ...data.skillTags.map(
                        (tag) => AppFilterChip(
                          key: Key('plan_skill_$tag'),
                          label: tag,
                          selected: selectedSkillTag == tag,
                          onTap: () => ref.read(selectedPlanSkillTagProvider.notifier).setTag(tag),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(title: 'Goals'),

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
                            Row(
                              children: [
                                Icon(
                                  isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                  size: 20,
                                  color: textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    goal.title,
                                    style: AppTypography.title(color: textPrimary),
                                  ),
                                ),
                                Text(
                                  '${node.completedCount}/${node.totalCount}',
                                  key: Key('plan_goal_count_${goal.id}'),
                                  style: AppTypography.tabular(AppTypography.caption(color: primary)),
                                ),
                              ],
                            ),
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
                                          color: primary.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(AppRadius.pill),
                                        ),
                                        child: Text(tag, style: AppTypography.caption(color: primary)),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: node.progress,
                                minHeight: 5,
                                backgroundColor: border,
                                valueColor: AlwaysStoppedAnimation<Color>(primary),
                              ),
                            ),

                            // Expanded Hierarchy Children (16px indent + vertical guide line)
                            if (isExpanded) ...[
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                margin: const EdgeInsets.only(left: AppSpacing.xs),
                                padding: const EdgeInsets.only(left: AppSpacing.lg),
                                decoration: BoxDecoration(
                                  border: Border(left: BorderSide(color: border, width: 1.5)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (goal.milestones.isNotEmpty) ...[
                                      _ChildLabel('MILESTONES', textSecondary),
                                      ...goal.milestones.map(
                                        (m) => InkWell(
                                          onTap: () async {
                                            await ref
                                                .read(goalRepositoryProvider)
                                                .toggleMilestone(m.id, !m.isCompleted);
                                            LifeOsSync.invalidatePlan(ref);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  m.isCompleted
                                                      ? Icons.check_circle_rounded
                                                      : Icons.radio_button_unchecked_rounded,
                                                  size: 18,
                                                  color: m.isCompleted ? AppColors.accent : primary,
                                                ),
                                                const SizedBox(width: AppSpacing.sm),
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
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                    ],
                                    if (node.projects.isNotEmpty) ...[
                                      _ChildLabel('PROJECTS', textSecondary),
                                      ...node.projects.map(
                                        (p) => Padding(
                                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: AppSpacing.categoryDotSize,
                                                height: AppSpacing.categoryDotSize,
                                                decoration: BoxDecoration(
                                                  color: AppCategory.work.color,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: AppSpacing.sm),
                                              Expanded(
                                                child: Text(p.title, style: AppTypography.body(color: textPrimary)),
                                              ),
                                              Text(
                                                '${(p.progressPercentage * 100).round()}%',
                                                style: AppTypography.tabular(
                                                  AppTypography.caption(color: textSecondary),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                    ],
                                    if (node.roadmaps.isNotEmpty) ...[
                                      _ChildLabel('ROADMAPS', textSecondary),
                                      ...node.roadmaps.map(
                                        (r) => InkWell(
                                          onTap: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => RoadmapDetailScreen(initialRoadmap: r),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: AppSpacing.categoryDotSize,
                                                  height: AppSpacing.categoryDotSize,
                                                  decoration: BoxDecoration(
                                                    color: AppCategory.learning.color,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: AppSpacing.sm),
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
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                    ],
                                    if (node.tasks.isNotEmpty) ...[
                                      _ChildLabel('TASKS', textSecondary),
                                      ...node.tasks.map(
                                        (t) => InkWell(
                                          key: Key('plan_task_toggle_${t.id}'),
                                          onTap: () async {
                                            await ref
                                                .read(taskRepositoryProvider)
                                                .toggleTaskCompletion(t.id, !t.isCompleted);
                                            LifeOsSync.invalidateTasks(ref);
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  t.isCompleted
                                                      ? Icons.check_box_rounded
                                                      : Icons.check_box_outline_blank_rounded,
                                                  size: 18,
                                                  color: t.isCompleted ? primary : textSecondary,
                                                ),
                                                const SizedBox(width: AppSpacing.sm),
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
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),

                // 3. Standalone Roadmaps (flat list, "Start" if 0 topics)
                if (data.unlinkedRoadmaps.isNotEmpty && selectedSkillTag == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  const SectionHeader(title: 'Roadmaps'),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    child: Column(
                      children: [
                        for (int i = 0; i < data.unlinkedRoadmaps.length; i++) ...[
                          TimeBlockRow(
                            timeLabel: data.unlinkedRoadmaps[i].totalTopicsCount > 0
                                ? '${data.unlinkedRoadmaps[i].completedTopicsCount}/${data.unlinkedRoadmaps[i].totalTopicsCount}'
                                : 'Start',
                            title: data.unlinkedRoadmaps[i].title,
                            category: AppCategory.learning,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoadmapDetailScreen(initialRoadmap: data.unlinkedRoadmaps[i]),
                              ),
                            ),
                            trailing: Icon(Icons.chevron_right_rounded, size: 18, color: textSecondary),
                          ),
                          if (i < data.unlinkedRoadmaps.length - 1)
                            Divider(height: 1, thickness: 1, color: border),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppEmptyState(
          icon: Icons.error_outline_rounded,
          message: 'Could not load your plan.',
          actionLabel: 'Retry',
          onAction: () => LifeOsSync.invalidatePlan(ref),
        ),
      ),
    );
  }
}

class _SummaryCountCell extends StatelessWidget {
  final String label;
  final int count;
  final VoidCallback onTap;

  const _SummaryCountCell({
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
              Text(
                '$count',
                style: AppTypography.tabular(AppTypography.title(color: textPrimary)),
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

class _ChildLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _ChildLabel(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: AppTypography.caption(color: color).copyWith(letterSpacing: 0.8),
      ),
    );
  }
}
