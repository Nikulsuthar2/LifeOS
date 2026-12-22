import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/goal_project.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../goals/providers/goal_provider.dart';
import '../../settings/screens/settings_screen.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  void _showAddProjectDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Project Name',
                hintText: 'e.g. LifeOS Flutter App, Money Tracker',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description / Scope',
                hintText: 'Deliverables and tech stack...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final title = titleController.text.trim();
              if (title.isEmpty) return;

              final project = Project(
                id: const Uuid().v4(),
                title: title,
                description: descController.text.trim(),
                color: 0xFF6366F1,
              );
              await ref.read(goalRepositoryProvider).insertProject(project);
              LifeOsSync.invalidatePlan(ref);
              if (dialogCtx.mounted) Navigator.pop(dialogCtx);
            },
            child: const Text('Create Project'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final projectsAsync = ref.watch(projectsListProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: Text('Projects', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            tooltip: 'New Project',
            icon: Icon(Icons.add_rounded, color: textPrimary),
            onPressed: _showAddProjectDialog,
          ),
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: border),
        ),
      ),
      body: Builder(
        builder: (context) {
          if (projectsAsync.hasError && !projectsAsync.hasValue) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              message: 'Could not load projects.',
              actionLabel: 'Retry',
              onAction: () => LifeOsSync.invalidatePlan(ref),
            );
          }
          if (!projectsAsync.hasValue) {
            return const Center(child: CircularProgressIndicator());
          }

          final projects = projectsAsync.requireValue;
          if (projects.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: AppCard(
                  child: AppEmptyState(
                    icon: Icons.layers_outlined,
                    message: 'No projects yet. Organize deliverables and feature backlogs here.',
                    actionLabel: 'New Project',
                    onAction: _showAddProjectDialog,
                  ),
                ),
              ),
            );
          }

          final completeBg = AppColors.success.withValues(alpha: isDark ? 0.18 : 0.12);
          final completeBorder = AppColors.success.withValues(alpha: 0.45);
          final completeText = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              100,
            ),
            itemCount: projects.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
            itemBuilder: (context, index) {
              final project = projects[index];
              final pct = (project.progressPercentage * 100).round();
              final upcomingCount = project.features.where((f) => f.status == 'upcoming').length;
              final inProgressCount = project.features.where((f) => f.status == 'in_progress').length;
              final doneCount = project.features.where((f) => f.status == 'done').length;
              final totalCount = project.features.length;
              final isComplete = totalCount > 0 && pct == 100;

              return AppCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProjectDetailScreen(projectId: project.id),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.layers_outlined, size: 18, color: AppCategory.work.color),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            project.title,
                            style: AppTypography.title(color: textPrimary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isComplete ? completeBg : elevated,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: isComplete ? completeBorder : border,
                            ),
                          ),
                          child: Text(
                            '$pct%',
                            style: AppTypography.tabular(
                              AppTypography.caption(
                                color: isComplete ? completeText : textPrimary,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
                      ],
                    ),
                    if (project.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        project.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(color: textSecondary),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: project.progressPercentage,
                        minHeight: 4,
                        backgroundColor: border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isComplete ? AppColors.success : primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _StageStatPill(
                          label: 'Upcoming $upcomingCount',
                          dotColor: textMuted,
                          elevated: elevated,
                          border: border,
                          textColor: textSecondary,
                        ),
                        _StageStatPill(
                          label: 'In Progress $inProgressCount',
                          dotColor: AppColors.warning,
                          elevated: elevated,
                          border: border,
                          textColor: textSecondary,
                        ),
                        _StageStatPill(
                          label: 'Done $doneCount',
                          dotColor: AppColors.success,
                          elevated: elevated,
                          border: border,
                          textColor: textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StageStatPill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final Color elevated;
  final Color border;
  final Color textColor;

  const _StageStatPill({
    required this.label,
    required this.dotColor,
    required this.elevated,
    required this.border,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: elevated,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label, style: AppTypography.tabular(AppTypography.caption(color: textColor))),
        ],
      ),
    );
  }
}

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final String projectId;

  const ProjectDetailScreen({super.key, required this.projectId});

  @override
  ConsumerState<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  static const _stages = ['upcoming', 'in_progress', 'done'];
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _stages.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddFeatureDialog(String projectId) {
    final titleController = TextEditingController();
    String status = _stages[_tabController.index];
    String priority = 'medium';

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Feature / Deliverable'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Feature Title',
                  hintText: 'e.g. SQLite Offline Cache Layer',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Initial Stage'),
                items: const [
                  DropdownMenuItem(value: 'upcoming', child: Text('Upcoming')),
                  DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                  DropdownMenuItem(value: 'done', child: Text('Done')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => status = val);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: priority,
                decoration: const InputDecoration(labelText: 'Priority'),
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                  DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => priority = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;

                final feature = ProjectFeature(
                  id: const Uuid().v4(),
                  projectId: projectId,
                  title: title,
                  status: status,
                  priority: priority,
                );
                await ref.read(goalRepositoryProvider).insertProjectFeature(feature);
                LifeOsSync.invalidatePlan(ref);
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              },
              child: const Text('Add Feature'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteProject(Project project) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project?'),
        content: Text('Delete "${project.title}" and all its features? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.urgent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(goalRepositoryProvider).deleteProject(project.id);
      LifeOsSync.invalidatePlan(ref);
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _confirmDeleteFeature(ProjectFeature feat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Feature?'),
        content: Text('Delete "${feat.title}" from this project?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.urgent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(goalRepositoryProvider).deleteProjectFeature(feat.id);
      LifeOsSync.invalidatePlan(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final projectsAsync = ref.watch(projectsListProvider);

    if (!projectsAsync.hasValue) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final project = projectsAsync.requireValue.cast<Project?>().firstWhere(
          (p) => p?.id == widget.projectId,
          orElse: () => null,
        );

    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: const Center(child: Text('Project not found')),
      );
    }

    final upcomingCount = project.features.where((f) => f.status == 'upcoming').length;
    final inProgressCount = project.features.where((f) => f.status == 'in_progress').length;
    final doneCount = project.features.where((f) => f.status == 'done').length;
    final pct = (project.progressPercentage * 100).round();
    final isComplete = project.features.isNotEmpty && pct == 100;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: Text(project.title, style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            tooltip: 'Add Feature',
            icon: Icon(Icons.add_rounded, color: textPrimary),
            onPressed: () => _showAddFeatureDialog(project.id),
          ),
          IconButton(
            tooltip: 'Delete Project',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.urgent),
            onPressed: () => _confirmDeleteProject(project),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Progress Bar integrated with AppBar background (no card/border)
          Container(
            width: double.infinity,
            color: bg,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (project.description.isNotEmpty) ...[
                  Text(
                    project.description,
                    style: AppTypography.caption(color: textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: LinearProgressIndicator(
                          value: project.progressPercentage,
                          minHeight: 5,
                          backgroundColor: border,
                          valueColor: AlwaysStoppedAnimation(
                            isComplete ? AppColors.success : primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '$pct% Done',
                      style: AppTypography.tabular(
                        AppTypography.caption(
                          color: isComplete ? AppColors.success : textPrimary,
                        ).copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Swipeable Stage TabBar + 1px bottom border
          TabBar(
            controller: _tabController,
            dividerColor: Colors.transparent,
            indicatorColor: primary,
            indicatorWeight: 2,
            labelColor: textPrimary,
            unselectedLabelColor: textSecondary,
            labelStyle: AppTypography.caption(color: textPrimary).copyWith(fontWeight: FontWeight.w600),
            unselectedLabelStyle: AppTypography.caption(color: textSecondary),
            tabs: [
              Tab(height: 44, text: 'Upcoming ($upcomingCount)'),
              Tab(height: 44, text: 'In Progress ($inProgressCount)'),
              Tab(height: 44, text: 'Done ($doneCount)'),
            ],
          ),
          Container(height: 1, color: border),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _stages.map((stage) {
                final stageFeatures = project.features.where((f) => f.status == stage).toList();
                if (stageFeatures.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                      child: AppCard(
                        child: AppEmptyState(
                          icon: Icons.layers_outlined,
                          message: 'No features in ${stage.replaceAll('_', ' ')}.',
                          actionLabel: 'Add Feature',
                          onAction: () => _showAddFeatureDialog(project.id),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                    AppSpacing.screenHorizontal,
                    100,
                  ),
                  itemCount: stageFeatures.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
                  itemBuilder: (context, idx) {
                    final feat = stageFeatures[idx];
                    final statusIcon = feat.status == 'done'
                        ? Icons.check_circle_rounded
                        : (feat.status == 'in_progress'
                            ? Icons.timelapse_rounded
                            : Icons.radio_button_unchecked_rounded);
                    final statusColor = feat.status == 'done'
                        ? AppColors.success
                        : (feat.status == 'in_progress' ? AppColors.warning : textMuted);

                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(statusIcon, size: 19, color: statusColor),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  feat.title,
                                  style: AppTypography.body(color: textPrimary).copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Change Priority',
                                onSelected: (prio) async {
                                  await ref
                                      .read(goalRepositoryProvider)
                                      .updateProjectFeaturePriority(feat.id, prio);
                                  LifeOsSync.invalidatePlan(ref);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'urgent', child: Text('Urgent')),
                                  PopupMenuItem(value: 'high', child: Text('High')),
                                  PopupMenuItem(value: 'medium', child: Text('Medium')),
                                  PopupMenuItem(value: 'low', child: Text('Low')),
                                ],
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: elevated,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        feat.priority.toUpperCase(),
                                        style: AppTypography.caption(
                                          color: feat.priority == 'urgent'
                                              ? AppColors.urgent
                                              : textSecondary,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(Icons.unfold_more_rounded, size: 12, color: textMuted),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Delete Feature',
                                icon: Icon(Icons.delete_outline_rounded, size: 17, color: textMuted),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                onPressed: () => _confirmDeleteFeature(feat),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // 1-Tap Inline Stage Switcher (no dropdown)
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: elevated,
                              borderRadius: BorderRadius.circular(AppRadius.inner),
                              border: Border.all(color: border),
                            ),
                            child: Row(
                              children: [
                                for (final target in const [
                                  ('upcoming', 'Upcoming'),
                                  ('in_progress', 'In Progress'),
                                  ('done', 'Done'),
                                ])
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: feat.status == target.$1
                                          ? null
                                          : () async {
                                              await ref
                                                  .read(goalRepositoryProvider)
                                                  .updateProjectFeatureStatus(feat.id, target.$1);
                                              LifeOsSync.invalidatePlan(ref);
                                            },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        decoration: BoxDecoration(
                                          color: feat.status == target.$1
                                              ? (isDark
                                                  ? AppColors.darkSurface
                                                  : AppColors.lightSurface)
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(AppRadius.sm),
                                          border: feat.status == target.$1
                                              ? Border.all(color: border)
                                              : null,
                                        ),
                                        child: Text(
                                          target.$2,
                                          textAlign: TextAlign.center,
                                          style: AppTypography.caption(
                                            color: feat.status == target.$1
                                                ? textPrimary
                                                : textSecondary,
                                          ).copyWith(
                                            fontWeight: feat.status == target.$1
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
