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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(sheetCtx).viewInsets.bottom),
          child: Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
              border: Border(top: BorderSide(color: border)),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Icon(Icons.layers_outlined, size: 20, color: AppCategory.work.color),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'New Project',
                        style: AppTypography.title(color: textPrimary),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      icon: Icon(Icons.close, size: 20, color: textMuted),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Project Name',
                    hintText: 'e.g. LifeOS Flutter App, Money Tracker',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description / Scope',
                    hintText: 'Deliverables and tech stack...',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  height: 48,
                  child: FilledButton(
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
                      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    },
                    child: const Text('Create Project'),
                  ),
                ),
              ],
            ),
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
              final inProgressCount =
                  project.features.where((f) => f.status == 'in_progress').length;
              final doneCount = project.features.where((f) => f.status == 'done').length;
              final totalCount = project.features.length;
              final isComplete = totalCount > 0 && pct == 100;

              return AppCard(
                padding: const EdgeInsets.all(18),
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
                        const SizedBox(width: AppSpacing.sm),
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
                      const SizedBox(height: 6),
                      Text(
                        project.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption(color: textSecondary),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: project.progressPercentage,
                        minHeight: 5,
                        backgroundColor: border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isComplete ? AppColors.success : primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
          final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                border: Border(top: BorderSide(color: border)),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Icon(Icons.add_task_rounded, size: 20, color: AppCategory.work.color),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Add Feature / Deliverable',
                          style: AppTypography.title(color: textPrimary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        icon: Icon(Icons.close, size: 20, color: textMuted),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: titleController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Feature Title',
                      hintText: 'e.g. SQLite Offline Cache Layer',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Initial Stage'),
                    items: const [
                      DropdownMenuItem(value: 'upcoming', child: Text('Upcoming')),
                      DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                      DropdownMenuItem(value: 'done', child: Text('Done')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => status = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                      if (val != null) setSheetState(() => priority = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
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
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      child: const Text('Add Feature'),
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

  void _showBulkPasteFeaturesSheet(String projectId) {
    final pasteController = TextEditingController();

    List<({String title, String priority, String status})> parseLines(String raw) {
      final results = <({String title, String priority, String status})>[];
      for (final rawLine in raw.split('\n')) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;
        final parts = line.split(';');
        final title = parts[0].trim();
        if (title.isEmpty) continue;

        final prioCode = parts.length > 1 ? parts[1].trim().toLowerCase() : 'm';
        final priority = switch (prioCode) {
          'u' || 'urgent' => 'urgent',
          'h' || 'high' => 'high',
          'l' || 'low' => 'low',
          _ => 'medium',
        };

        final stateCode = parts.length > 2 ? parts[2].trim().toLowerCase() : 'u';
        final status = switch (stateCode) {
          'p' || 'in_progress' || 'progress' || 'doing' || 'active' => 'in_progress',
          'd' || 'done' || 'complete' || 'completed' => 'done',
          _ => 'upcoming',
        };

        results.add((title: title, priority: priority, status: status));
      }
      return results;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
          final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
          final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
          final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
          final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
          final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

          final parsed = parseLines(pasteController.text);

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                border: Border(top: BorderSide(color: border)),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Icon(Icons.playlist_add_rounded, size: 22, color: AppCategory.work.color),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Bulk Paste Features',
                          style: AppTypography.title(color: textPrimary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetCtx),
                        icon: Icon(Icons.close, size: 20, color: textMuted),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: elevated,
                      borderRadius: BorderRadius.circular(AppRadius.inner),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      'Format: Title;Priority(U|H|M|L);State(U|P|D)\nExample:\nAuth Flow;U;U\nOffline Sync;H;P',
                      style: AppTypography.caption(color: textSecondary).copyWith(fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: pasteController,
                    autofocus: true,
                    minLines: 4,
                    maxLines: 8,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Paste feature lines',
                      hintText: 'feature1;U;U\nfeature2;H;P',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: parsed.isEmpty
                          ? null
                          : () async {
                              final repo = ref.read(goalRepositoryProvider);
                              for (final item in parsed) {
                                await repo.insertProjectFeature(
                                  ProjectFeature(
                                    id: const Uuid().v4(),
                                    projectId: projectId,
                                    title: item.title,
                                    priority: item.priority,
                                    status: item.status,
                                  ),
                                );
                              }
                              LifeOsSync.invalidatePlan(ref);
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                            },
                      child: Text(
                        parsed.isEmpty
                            ? 'Add Features'
                            : 'Add ${parsed.length} Feature${parsed.length == 1 ? '' : 's'}',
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
            tooltip: 'Bulk Paste Features',
            icon: Icon(Icons.playlist_add_rounded, color: textSecondary),
            onPressed: () => _showBulkPasteFeaturesSheet(project.id),
          ),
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
                const prioOrder = {'urgent': 0, 'high': 1, 'medium': 2, 'low': 3};
                final stageFeatures = project.features.where((f) => f.status == stage).toList()
                  ..sort((a, b) => (prioOrder[a.priority] ?? 2).compareTo(prioOrder[b.priority] ?? 2));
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

                    final prioColor = switch (feat.priority) {
                      'urgent' => AppColors.urgent,
                      'high' => AppColors.warning,
                      'low' => AppColors.success,
                      _ => primary,
                    };
                    final prioLabel = switch (feat.priority) {
                      'urgent' => 'Urg',
                      'high' => 'High',
                      'low' => 'Low',
                      _ => 'Med',
                    };

                    return AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Row 1: Status icon + full-width feature title
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(statusIcon, size: 18, color: statusColor),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  feat.title,
                                  style: AppTypography.body(color: textPrimary).copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // Row 2: Priority (colored) + State Switcher (flex: 1) + Rounded Delete button
                          Row(
                            children: [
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
                                  height: 34,
                                  padding: const EdgeInsets.symmetric(horizontal: 9),
                                  decoration: BoxDecoration(
                                    color: prioColor.withValues(alpha: 0.13),
                                    borderRadius: BorderRadius.circular(AppRadius.inner),
                                    border: Border.all(color: prioColor.withValues(alpha: 0.35)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: prioColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        prioLabel,
                                        style: AppTypography.caption(color: prioColor)
                                            .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(Icons.unfold_more_rounded, size: 12, color: prioColor),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 1,
                                child: Container(
                                  height: 34,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: elevated,
                                    borderRadius: BorderRadius.circular(AppRadius.inner),
                                    border: Border.all(color: border),
                                  ),
                                  child: Row(
                                    children: [
                                      for (final target in const [
                                        ('upcoming', 'Todo'),
                                        ('in_progress', 'Doing'),
                                        ('done', 'Done'),
                                      ])
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: feat.status == target.$1
                                                ? null
                                                : () async {
                                                    await ref
                                                        .read(goalRepositoryProvider)
                                                        .updateProjectFeatureStatus(
                                                          feat.id,
                                                          target.$1,
                                                        );
                                                    LifeOsSync.invalidatePlan(ref);
                                                  },
                                            child: Container(
                                              alignment: Alignment.center,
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
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption(
                                                  color: feat.status == target.$1
                                                      ? textPrimary
                                                      : textSecondary,
                                                ).copyWith(
                                                  fontSize: 11,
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
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () => _confirmDeleteFeature(feat),
                                borderRadius: BorderRadius.circular(AppRadius.inner),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: AppColors.urgent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(AppRadius.inner),
                                    border: Border.all(
                                      color: AppColors.urgent.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: AppColors.urgent,
                                  ),
                                ),
                              ),
                            ],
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
