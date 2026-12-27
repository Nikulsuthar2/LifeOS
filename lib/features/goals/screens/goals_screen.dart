import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/goal_project.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/models/task.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../learning/providers/roadmap_provider.dart';
import '../../settings/screens/settings_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../providers/goal_provider.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _categories = [
    'All',
    'Career',
    'Health',
    'Finance',
    'Learning',
    'Personal',
    'Creativity',
  ];

  late final TabController _tabController;
  final Set<String> _expandedGoalIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddGoalDialog({Goal? existingGoal}) {
    final titleController = TextEditingController(text: existingGoal?.title ?? '');
    final descController = TextEditingController(text: existingGoal?.description ?? '');
    String category = existingGoal?.category ?? 'Career';
    DateTime? targetDate = existingGoal?.targetDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
          final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
          final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
          final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
          final primary = Theme.of(ctx).colorScheme.primary;
          final onPrimary = Theme.of(ctx).colorScheme.onPrimary;

          return Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
              border: Border(top: BorderSide(color: border)),
            ),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    existingGoal != null ? 'Edit Goal' : 'New Life Goal',
                    style: AppTypography.title(color: textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Goal Title',
                      hintText: 'e.g. Master AI Engineering, Run Marathon',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Why this goal matters',
                      hintText: 'Core motivation and desired outcome...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: ['Career', 'Health', 'Finance', 'Learning', 'Personal', 'Creativity']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        targetDate != null
                            ? 'Target: ${DateFormat('MMM yyyy').format(targetDate!)}'
                            : 'No target deadline',
                        style: AppTypography.caption(color: textSecondary),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: targetDate ?? DateTime.now().add(const Duration(days: 90)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) setSheetState(() => targetDate = picked);
                        },
                        child: const Text('Pick Date'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                      ),
                      onPressed: () async {
                        final title = titleController.text.trim();
                        if (title.isEmpty) return;

                        final repo = ref.read(goalRepositoryProvider);
                        if (existingGoal != null) {
                          final updated = existingGoal.copyWith(
                            title: title,
                            description: descController.text.trim(),
                            category: category,
                            targetDate: targetDate,
                          );
                          await repo.updateGoal(updated);
                        } else {
                          final newGoal = Goal(
                            id: const Uuid().v4(),
                            title: title,
                            description: descController.text.trim(),
                            category: category,
                            targetDate: targetDate,
                          );
                          await repo.insertGoal(newGoal);
                        }

                        LifeOsSync.invalidatePlan(ref);
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      child: Text(
                        existingGoal != null ? 'Save Changes' : 'Create Goal',
                        style: TextStyle(fontWeight: FontWeight.w600, color: onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDeleteGoal(Goal goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Goal?'),
        content: Text(
          'Delete "${goal.title}" and its milestones? Linked projects, roadmaps, and tasks will remain.',
        ),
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
      await ref.read(goalRepositoryProvider).deleteGoal(goal.id);
      LifeOsSync.invalidatePlan(ref);
    }
  }

  void _showAddLinkedItemSheet(String goalId, String kind) {
    final titleController = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    final label = kind == 'project'
        ? 'Project'
        : (kind == 'roadmap' ? 'Roadmap' : 'Task');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
        final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
        final primary = Theme.of(sheetCtx).colorScheme.primary;
        final onPrimary = Theme.of(sheetCtx).colorScheme.onPrimary;

        final existingProjects = (ref.read(projectsListProvider).value ?? [])
            .where((p) => p.goalId != goalId)
            .toList();
        final existingRoadmaps = (ref.read(roadmapsListProvider).value ?? [])
            .where((r) => r.goalId != goalId)
            .toList();
        final existingTasks = (ref.read(tasksListProvider).value ?? [])
            .where((t) => t.goalId != goalId && !t.isCompleted)
            .toList();

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
            border: Border(top: BorderSide(color: border)),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            MediaQuery.of(sheetCtx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('Link or Create $label', style: AppTypography.title(color: textPrimary)),
              const SizedBox(height: AppSpacing.md),

              // Create New Input + Button (matched 48px height)
              SizedBox(
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          hintText: 'Create new $label...',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                      ),
                      onPressed: () async {
                        final title = titleController.text.trim();
                        if (title.isEmpty) return;

                        if (kind == 'project') {
                          await ref.read(goalRepositoryProvider).insertProject(
                                Project(id: const Uuid().v4(), title: title, goalId: goalId),
                              );
                          LifeOsSync.invalidatePlan(ref);
                        } else if (kind == 'roadmap') {
                          await ref.read(roadmapRepositoryProvider).insertRoadmap(
                                Roadmap(id: const Uuid().v4(), title: title, goalId: goalId),
                              );
                          LifeOsSync.invalidatePlan(ref);
                        } else {
                          final now = DateTime.now();
                          await ref.read(taskRepositoryProvider).insertTask(
                                TaskItem(
                                  id: const Uuid().v4(),
                                  title: title,
                                  goalId: goalId,
                                  dueDate: DateTime(now.year, now.month, now.day),
                                  createdAt: now,
                                  updatedAt: now,
                                ),
                              );
                          LifeOsSync.invalidateTasks(ref);
                        }
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                        messenger.showSnackBar(
                          SnackBar(content: Text('$label "$title" added to goal.')),
                        );
                      },
                      child: Text('Create', style: TextStyle(color: onPrimary)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),
              Text(
                'OR CHOOSE EXISTING ${label.toUpperCase()}',
                style: AppTypography.caption(color: textSecondary).copyWith(letterSpacing: 0.7),
              ),
              const SizedBox(height: AppSpacing.sm),

              Flexible(
                child: Builder(
                  builder: (context) {
                    if (kind == 'project') {
                      if (existingProjects.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                          child: Text(
                            'No other projects available to link.',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: existingProjects.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final p = existingProjects[idx];
                          return ListTile(
                            tileColor: elevated,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.inner),
                              side: BorderSide(color: border),
                            ),
                            leading: Icon(Icons.layers_outlined, color: AppCategory.work.color),
                            title: Text(p.title, style: AppTypography.body(color: textPrimary)),
                            trailing: const Icon(Icons.add_link_rounded, size: 18),
                            onTap: () async {
                              await ref.read(goalRepositoryProvider).updateProject(
                                    p.copyWith(goalId: goalId),
                                  );
                              LifeOsSync.invalidatePlan(ref);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              messenger.showSnackBar(
                                SnackBar(content: Text('Linked project "${p.title}" to goal.')),
                              );
                            },
                          );
                        },
                      );
                    } else if (kind == 'roadmap') {
                      if (existingRoadmaps.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                          child: Text(
                            'No other roadmaps available to link.',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: existingRoadmaps.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final r = existingRoadmaps[idx];
                          return ListTile(
                            tileColor: elevated,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.inner),
                              side: BorderSide(color: border),
                            ),
                            leading: Icon(Icons.route_rounded, color: AppCategory.learning.color),
                            title: Text(r.title, style: AppTypography.body(color: textPrimary)),
                            trailing: const Icon(Icons.add_link_rounded, size: 18),
                            onTap: () async {
                              await ref.read(roadmapRepositoryProvider).updateRoadmap(
                                    r.copyWith(goalId: goalId),
                                  );
                              LifeOsSync.invalidatePlan(ref);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              messenger.showSnackBar(
                                SnackBar(content: Text('Linked roadmap "${r.title}" to goal.')),
                              );
                            },
                          );
                        },
                      );
                    } else {
                      if (existingTasks.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                          child: Text(
                            'No open tasks available to link.',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: existingTasks.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final t = existingTasks[idx];
                          return ListTile(
                            tileColor: elevated,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.inner),
                              side: BorderSide(color: border),
                            ),
                            leading: const Icon(Icons.check_circle_outline_rounded),
                            title: Text(t.title, style: AppTypography.body(color: textPrimary)),
                            trailing: const Icon(Icons.add_link_rounded, size: 18),
                            onTap: () async {
                              await ref.read(taskRepositoryProvider).updateTask(
                                    t.copyWith(goalId: goalId),
                                  );
                              LifeOsSync.invalidateTasks(ref);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              messenger.showSnackBar(
                                SnackBar(content: Text('Linked task "${t.title}" to goal.')),
                              );
                            },
                          );
                        },
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddMilestoneDialog(String goalId) {
    final titleController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final primary = Theme.of(sheetCtx).colorScheme.primary;
        final onPrimary = Theme.of(sheetCtx).colorScheme.onPrimary;

        return Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
            border: Border(top: BorderSide(color: border)),
          ),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            MediaQuery.of(sheetCtx).viewInsets.bottom + AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('Add Milestone', style: AppTypography.title(color: textPrimary)),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Milestone Title',
                  hintText: 'e.g. Complete System Design course',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                  ),
                  onPressed: () async {
                    final title = titleController.text.trim();
                    if (title.isEmpty) return;

                    final milestone = Milestone(
                      id: const Uuid().v4(),
                      goalId: goalId,
                      title: title,
                    );
                    await ref.read(goalRepositoryProvider).insertMilestone(milestone);
                    LifeOsSync.invalidatePlan(ref);
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                  },
                  child: Text('Add Milestone', style: TextStyle(fontWeight: FontWeight.w600, color: onPrimary)),
                ),
              ),
            ],
          ),
        );
      },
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

    final goalsAsync = ref.watch(goalsListProvider);
    final allProjects = ref.watch(projectsListProvider).value ?? const <Project>[];
    final allRoadmaps = ref.watch(roadmapsListProvider).value ?? const <Roadmap>[];
    final allTasks = ref.watch(tasksListProvider).value ?? const <TaskItem>[];

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textSecondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Goals & Milestones', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            tooltip: 'New Goal',
            icon: Icon(Icons.add_rounded, color: textPrimary),
            onPressed: () => _showAddGoalDialog(),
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
          preferredSize: const Size.fromHeight(45),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorColor: primary,
                indicatorWeight: 2,
                labelColor: textPrimary,
                unselectedLabelColor: textSecondary,
                labelStyle: AppTypography.caption(color: textPrimary).copyWith(fontWeight: FontWeight.w600),
                unselectedLabelStyle: AppTypography.caption(color: textSecondary),
                tabs: _categories.map((c) => Tab(height: 44, text: c)).toList(),
              ),
              Container(height: 1, color: border),
            ],
          ),
        ),
      ),
      body: Builder(
        builder: (context) {
          if (goalsAsync.hasError && !goalsAsync.hasValue) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              message: 'Could not load goals.',
              actionLabel: 'Retry',
              onAction: () => LifeOsSync.invalidatePlan(ref),
            );
          }
          if (!goalsAsync.hasValue) {
            return const Center(child: CircularProgressIndicator());
          }

          final goals = goalsAsync.requireValue;
          final completeBg = AppColors.success.withValues(alpha: isDark ? 0.18 : 0.12);
          final completeBorder = AppColors.success.withValues(alpha: 0.45);
          final completeText = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);

          return TabBarView(
            controller: _tabController,
            children: _categories.map((category) {
              final filtered = category == 'All'
                  ? goals
                  : goals.where((g) => g.category == category).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                    child: AppCard(
                      child: AppEmptyState(
                        icon: Icons.flag_outlined,
                        message: 'No goals in $category yet.',
                        actionLabel: 'New Goal',
                        onAction: () => _showAddGoalDialog(),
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
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
                itemBuilder: (context, index) {
                  final goal = filtered[index];
                  final progress = goal.progressPercentage;
                  final pct = (progress * 100).round();
                  final isDone = pct == 100 && (goal.milestones.isNotEmpty || goal.status == 'completed');
                  final isExpanded = _expandedGoalIds.contains(goal.id);

                  final linkedProjects = allProjects.where((p) => p.goalId == goal.id).toList();
                  final linkedRoadmaps = allRoadmaps.where((r) => r.goalId == goal.id).toList();
                  final linkedTasks = allTasks.where((t) => t.goalId == goal.id).toList();
                  final totalLinked =
                      linkedProjects.length + linkedRoadmaps.length + linkedTasks.length;

                  return AppCard(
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
                              child: Text(goal.title, style: AppTypography.title(color: textPrimary)),
                            ),
                            if (goal.milestones.isEmpty) ...[
                              InkWell(
                                onTap: () async {
                                  final nextStatus =
                                      goal.status == 'completed' ? 'active' : 'completed';
                                  await ref.read(goalRepositoryProvider).updateGoal(
                                        goal.copyWith(status: nextStatus),
                                      );
                                  LifeOsSync.invalidatePlan(ref);
                                },
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: goal.status == 'completed' ? completeBg : elevated,
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    border: Border.all(
                                      color: goal.status == 'completed' ? completeBorder : border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        goal.status == 'completed'
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        size: 13,
                                        color: goal.status == 'completed'
                                            ? completeText
                                            : textSecondary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        goal.status == 'completed' ? 'Done' : 'Complete',
                                        style: AppTypography.caption(
                                          color: goal.status == 'completed'
                                              ? completeText
                                              : textSecondary,
                                        ).copyWith(fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                            ],
                            IconButton(
                              icon: Icon(Icons.edit_outlined, size: 17, color: textSecondary),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              tooltip: 'Edit Goal',
                              onPressed: () => _showAddGoalDialog(existingGoal: goal),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.urgent),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              tooltip: 'Delete Goal',
                              onPressed: () => _confirmDeleteGoal(goal),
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
                                    'Target ${DateFormat('MMM yyyy').format(goal.targetDate!)}',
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
                            maxLines: isExpanded ? null : 2,
                            overflow: isExpanded ? null : TextOverflow.ellipsis,
                            style: AppTypography.caption(color: textMuted),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),

                        // Progress Row
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 5,
                                  backgroundColor: border,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isDone ? AppColors.success : primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isDone ? completeBg : elevated,
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                border: Border.all(color: isDone ? completeBorder : border),
                              ),
                              child: Text(
                                '$pct%',
                                style: AppTypography.tabular(
                                  AppTypography.caption(color: isDone ? completeText : textPrimary),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        // Foldable Summary Row
                        Row(
                          children: [
                            Text(
                              '${goal.milestones.length} milestone${goal.milestones.length == 1 ? '' : 's'} · $totalLinked linked',
                              style: AppTypography.caption(color: textSecondary),
                            ),
                            const Spacer(),
                            Icon(
                              isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                              size: 18,
                              color: textSecondary,
                            ),
                          ],
                        ),

                        if (isExpanded) ...[
                          const SizedBox(height: AppSpacing.md),

                        // Milestones Inset Box (full-bleed header divider)
                        Container(
                          decoration: BoxDecoration(
                            color: elevated,
                            borderRadius: BorderRadius.circular(AppRadius.inner),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.check_circle_outline_rounded, size: 14, color: textSecondary),
                                    const SizedBox(width: 6),
                                    Text(
                                      'MILESTONES (${goal.milestones.where((m) => m.isCompleted).length}/${goal.milestones.length})',
                                      style: AppTypography.caption(color: textSecondary).copyWith(
                                        letterSpacing: 0.6,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () => _showAddMilestoneDialog(goal.id),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        child: Text(
                                          '+ Add',
                                          style: AppTypography.caption(color: primary).copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (goal.milestones.isNotEmpty) ...[
                                Divider(height: 1, thickness: 1, color: border),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: AppSpacing.xs,
                                  ),
                                  child: Column(
                                    children: goal.milestones.map((milestone) {
                                      return InkWell(
                                        onTap: () async {
                                          await ref.read(goalRepositoryProvider).toggleMilestone(
                                                milestone.id,
                                                !milestone.isCompleted,
                                              );
                                          LifeOsSync.invalidatePlan(ref);
                                        },
                                        borderRadius: BorderRadius.circular(6),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 3),
                                          child: Row(
                                            children: [
                                              Icon(
                                                milestone.isCompleted
                                                    ? Icons.check_circle_rounded
                                                    : Icons.radio_button_unchecked_rounded,
                                                size: 18,
                                                color: milestone.isCompleted ? AppColors.success : textMuted,
                                              ),
                                              const SizedBox(width: AppSpacing.md),
                                              Expanded(
                                                child: Text(
                                                  milestone.title,
                                                  style: AppTypography.body(
                                                    color: milestone.isCompleted ? textMuted : textPrimary,
                                                  ).copyWith(
                                                    decoration: milestone.isCompleted
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: Icon(Icons.close_rounded, size: 15, color: textMuted),
                                                padding: EdgeInsets.zero,
                                                constraints: const BoxConstraints(),
                                                onPressed: () async {
                                                  await ref
                                                      .read(goalRepositoryProvider)
                                                      .deleteMilestone(milestone.id);
                                                  LifeOsSync.invalidatePlan(ref);
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Linked Projects, Roadmaps & Tasks (structured inset box with unlink)
                        Builder(
                          builder: (context) {
                            final linkedProjects = allProjects.where((p) => p.goalId == goal.id).toList();
                            final linkedRoadmaps = allRoadmaps.where((r) => r.goalId == goal.id).toList();
                            final linkedTasks = allTasks.where((t) => t.goalId == goal.id).toList();
                            final totalLinked =
                                linkedProjects.length + linkedRoadmaps.length + linkedTasks.length;
                            if (totalLinked == 0) {
                              return const SizedBox.shrink();
                            }

                            final rows = <Widget>[
                              ...linkedProjects.map(
                                (p) => _LinkedGoalRow(
                                  icon: Icons.layers_outlined,
                                  iconColor: AppCategory.work.color,
                                  title: p.title,
                                  subtitle: 'Project · ${(p.progressPercentage * 100).round()}%',
                                  textPrimary: textPrimary,
                                  textMuted: textMuted,
                                  onUnlink: () async {
                                    await ref
                                        .read(goalRepositoryProvider)
                                        .updateProject(p.copyWith(clearGoalId: true));
                                    LifeOsSync.invalidatePlan(ref);
                                  },
                                ),
                              ),
                              ...linkedRoadmaps.map(
                                (r) => _LinkedGoalRow(
                                  icon: Icons.route_rounded,
                                  iconColor: AppCategory.learning.color,
                                  title: r.title,
                                  subtitle: r.totalTopicsCount > 0
                                      ? 'Roadmap · ${r.completedTopicsCount}/${r.totalTopicsCount}'
                                      : 'Roadmap',
                                  textPrimary: textPrimary,
                                  textMuted: textMuted,
                                  onUnlink: () async {
                                    await ref
                                        .read(roadmapRepositoryProvider)
                                        .updateRoadmap(r.copyWith(clearGoalId: true));
                                    LifeOsSync.invalidatePlan(ref);
                                  },
                                ),
                              ),
                              ...linkedTasks.map(
                                (t) => _LinkedGoalRow(
                                  icon: t.isCompleted
                                      ? Icons.check_circle_rounded
                                      : Icons.check_circle_outline_rounded,
                                  iconColor: t.isCompleted ? AppColors.success : textSecondary,
                                  title: t.title,
                                  subtitle: t.isCompleted ? 'Task · Done' : 'Task',
                                  textPrimary: t.isCompleted ? textMuted : textPrimary,
                                  textMuted: textMuted,
                                  strikethrough: t.isCompleted,
                                  onUnlink: () async {
                                    await ref
                                        .read(taskRepositoryProvider)
                                        .updateTask(t.copyWith(clearGoalId: true));
                                    LifeOsSync.invalidateTasks(ref);
                                  },
                                ),
                              ),
                            ];

                            return Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.md),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: elevated,
                                  borderRadius: BorderRadius.circular(AppRadius.inner),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.sm,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(Icons.link_rounded, size: 14, color: textSecondary),
                                          const SizedBox(width: 6),
                                          Text(
                                            'LINKED ($totalLinked)',
                                            style: AppTypography.caption(color: textSecondary).copyWith(
                                              letterSpacing: 0.6,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Divider(height: 1, thickness: 1, color: border),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.md,
                                        vertical: AppSpacing.xs,
                                      ),
                                      child: Column(
                                        children: [
                                          for (int i = 0; i < rows.length; i++) ...[
                                            rows[i],
                                            if (i < rows.length - 1)
                                              Divider(height: 1, thickness: 1, color: border),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                        // Quick Link / Create Actions (Project, Roadmap, Task)
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showAddLinkedItemSheet(goal.id, 'project'),
                              icon: const Icon(Icons.layers_outlined, size: 14),
                              label: const Text('Project', style: TextStyle(fontSize: 12)),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _showAddLinkedItemSheet(goal.id, 'roadmap'),
                              icon: const Icon(Icons.route_rounded, size: 14),
                              label: const Text('Roadmap', style: TextStyle(fontSize: 12)),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _showAddLinkedItemSheet(goal.id, 'task'),
                              icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
                              label: const Text('Task', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        ],
                      ],
                    ),
                  );
                },
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class _LinkedGoalRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color textPrimary;
  final Color textMuted;
  final bool strikethrough;
  final VoidCallback onUnlink;

  const _LinkedGoalRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.textPrimary,
    required this.textMuted,
    this.strikethrough = false,
    required this.onUnlink,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(color: textPrimary).copyWith(
                    decoration: strikethrough ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(subtitle, style: AppTypography.caption(color: textMuted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove from goal',
            icon: Icon(Icons.close_rounded, size: 15, color: textMuted),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: onUnlink,
          ),
        ],
      ),
    );
  }
}
