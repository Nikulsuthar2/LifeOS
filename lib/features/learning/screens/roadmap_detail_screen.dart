import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/roadmap_provider.dart';
import 'topic_detail_screen.dart';

class RoadmapDetailScreen extends ConsumerStatefulWidget {
  final Roadmap initialRoadmap;

  const RoadmapDetailScreen({super.key, required this.initialRoadmap});

  @override
  ConsumerState<RoadmapDetailScreen> createState() => _RoadmapDetailScreenState();
}

class _RoadmapDetailScreenState extends ConsumerState<RoadmapDetailScreen> {
  final _stageTitleController = TextEditingController();
  final _stageDescController = TextEditingController();

  final _topicTitleController = TextEditingController();
  final _topicDescController = TextEditingController();
  double _topicEstHours = 4.0;

  @override
  void dispose() {
    _stageTitleController.dispose();
    _stageDescController.dispose();
    _topicTitleController.dispose();
    _topicDescController.dispose();
    super.dispose();
  }

  void _showEditRoadmapDialog(Roadmap roadmap) {
    final titleCtrl = TextEditingController(text: roadmap.title);
    final descCtrl = TextEditingController(text: roadmap.description);
    String category = roadmap.category;
    const categories = ['Tech', 'AI/ML', 'Design', 'Business', 'Language'];
    if (!categories.contains(category)) category = 'Tech';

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
          final primary = Theme.of(ctx).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;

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
                      Icon(Icons.route_outlined, size: 20, color: AppCategory.learning.color),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Edit Roadmap',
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
                    controller: titleCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Roadmap Title'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: descCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      DropdownMenuItem(value: 'Tech', child: Text('Tech & Software')),
                      DropdownMenuItem(value: 'AI/ML', child: Text('AI & Machine Learning')),
                      DropdownMenuItem(value: 'Design', child: Text('Design & UI/UX')),
                      DropdownMenuItem(value: 'Business', child: Text('Business & Systems')),
                      DropdownMenuItem(value: 'Language', child: Text('Language & Writing')),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                      ),
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        await ref.read(roadmapRepositoryProvider).updateRoadmap(
                              roadmap.copyWith(
                                title: title,
                                description: descCtrl.text.trim(),
                                category: category,
                              ),
                            );
                        ref.invalidate(roadmapsListProvider);
                        ref.invalidate(activeRoadmapSpotlightProvider);
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      child: const Text('Save Changes'),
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

  void _showAddStageDialog(String roadmapId, int currentStagesCount, {RoadmapStage? stage}) {
    _stageTitleController.text = stage?.title ?? '';
    _stageDescController.text = stage?.description ?? '';

    showDialog(
      context: context,
      builder: (dialogCtx) {
        final primary = Theme.of(dialogCtx).colorScheme.primary;
        final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
            ? const Color(0xFF141416)
            : Colors.white;
        return AlertDialog(
          title: Text(stage == null ? 'Add Learning Stage' : 'Edit Learning Stage'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _stageTitleController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Stage Title',
                  hintText: 'e.g. Stage 3: Systems',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _stageDescController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Description or goals',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: onPrimary),
              onPressed: () async {
                final title = _stageTitleController.text.trim();
                if (title.isEmpty) return;

                final repo = ref.read(roadmapRepositoryProvider);
                if (stage == null) {
                  final newStage = RoadmapStage(
                    id: const Uuid().v4(),
                    roadmapId: roadmapId,
                    title: title,
                    description: _stageDescController.text.trim(),
                    position: currentStagesCount,
                  );
                  await repo.insertStage(newStage);
                } else {
                  await repo.updateStage(
                    stage.copyWith(
                      title: title,
                      description: _stageDescController.text.trim(),
                    ),
                  );
                }

                _stageTitleController.clear();
                _stageDescController.clear();
                ref.invalidate(roadmapsListProvider);
                if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              },
              child: Text(stage == null ? 'Add Stage' : 'Save'),
            ),
          ],
        );
      },
    );
  }

  void _showAddTopicDialog(String stageId, int currentTopicsCount, {Topic? topic}) {
    _topicTitleController.text = topic?.title ?? '';
    _topicDescController.text = topic?.description ?? '';
    _topicEstHours = topic?.estimatedHours ?? 4.0;
    const hourOptions = [1.0, 2.0, 4.0, 6.0, 8.0, 12.0, 20.0];
    if (!hourOptions.contains(_topicEstHours)) _topicEstHours = 4.0;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final primary = Theme.of(context).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;
          return AlertDialog(
            title: Text(topic == null ? 'Add Topic' : 'Edit Topic'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _topicTitleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Topic Title',
                    hintText: 'e.g. Dynamic Programming',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _topicDescController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Topic description',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<double>(
                  initialValue: _topicEstHours,
                  decoration: const InputDecoration(labelText: 'Estimated Hours'),
                  items: hourOptions.map((h) {
                    return DropdownMenuItem(value: h, child: Text('$h hours'));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => _topicEstHours = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: onPrimary),
                onPressed: () async {
                  final title = _topicTitleController.text.trim();
                  if (title.isEmpty) return;

                  final repo = ref.read(roadmapRepositoryProvider);
                  if (topic == null) {
                    final newTopic = Topic(
                      id: const Uuid().v4(),
                      stageId: stageId,
                      title: title,
                      description: _topicDescController.text.trim(),
                      position: currentTopicsCount,
                      status: TopicStatus.available,
                      estimatedHours: _topicEstHours,
                    );
                    await repo.insertTopic(newTopic);
                  } else {
                    await repo.updateTopic(
                      topic.copyWith(
                        title: title,
                        description: _topicDescController.text.trim(),
                        estimatedHours: _topicEstHours,
                      ),
                    );
                  }

                  _topicTitleController.clear();
                  _topicDescController.clear();
                  ref.invalidate(roadmapsListProvider);
                  ref.invalidate(activeRoadmapSpotlightProvider);
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                },
                child: Text(topic == null ? 'Add Topic' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _getStatusColor(TopicStatus status) {
    switch (status) {
      case TopicStatus.completed:
        return AppColors.success;
      case TopicStatus.inProgress:
        return AppColors.primaryLight;
      case TopicStatus.available:
        return AppColors.secondary;
      case TopicStatus.locked:
        return AppColors.darkTextMuted;
      case TopicStatus.onHold:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roadmapsAsync = ref.watch(roadmapsListProvider);

    return roadmapsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, s) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (roadmaps) {
        final roadmap = roadmaps.firstWhere(
          (r) => r.id == widget.initialRoadmap.id,
          orElse: () => widget.initialRoadmap,
        );

        final totalTopics = roadmap.totalTopicsCount;
        final completedTopics = roadmap.completedTopicsCount;
        final progress = roadmap.progressPercentage;

        final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final bg = Theme.of(context).scaffoldBackgroundColor;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: bg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleSpacing: 4,
            title: Text(roadmap.title, style: AppTypography.title(color: textPrimary)),
            actions: [
              IconButton(
                icon: Icon(Icons.edit_outlined, size: 20, color: textSecondary),
                tooltip: 'Edit Roadmap',
                onPressed: () => _showEditRoadmapDialog(roadmap),
              ),
              IconButton(
                icon: Icon(Icons.add_rounded, color: textPrimary),
                tooltip: 'Add Stage',
                onPressed: () => _showAddStageDialog(roadmap.id, roadmap.stages.length),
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
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: AppSpacing.lg),
                // Flat Page Header Overview (no card wrapper)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 56,
                                height: 56,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 5,
                                  backgroundColor: border,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    progress == 1.0
                                        ? AppColors.success
                                        : Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                              Text(
                                '${(progress * 100).round()}%',
                                style: AppTypography.tabular(
                                  AppTypography.caption(color: textPrimary).copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$completedTopics of $totalTopics topics completed',
                                style: AppTypography.body(color: textPrimary).copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${roadmap.stages.length} stage${roadmap.stages.length == 1 ? '' : 's'}',
                                style: AppTypography.caption(color: textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            roadmap.category,
                            style: AppTypography.caption(
                              color: Theme.of(context).colorScheme.primary,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (roadmap.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        roadmap.description,
                        style: AppTypography.caption(color: textSecondary),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                const SizedBox(height: AppSpacing.lg),
                // Stages & Topics Accordion
                Text(
                  'Learning Stages',
                  style: AppTypography.title(color: textPrimary),
                ),
                const SizedBox(height: 12),

                ...roadmap.stages.asMap().entries.map((stageEntry) {
                  final stageIdx = stageEntry.key;
                  final stage = stageEntry.value;
                  final isStageComplete = stage.topics.isNotEmpty &&
                      stage.topics.every((t) => t.status == TopicStatus.completed);

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Material(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                        initiallyExpanded: true,
                        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                stage.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isStageComplete
                                    ? AppColors.success.withValues(alpha: 0.15)
                                    : (isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${stage.completedTopicsCount}/${stage.topics.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isStageComplete
                                      ? AppColors.success
                                      : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded, size: 18),
                              padding: EdgeInsets.zero,
                              onSelected: (val) async {
                                final repo = ref.read(roadmapRepositoryProvider);
                                if (val == 'move_up' && stageIdx > 0) {
                                  final ids = roadmap.stages.map((s) => s.id).toList();
                                  final id = ids.removeAt(stageIdx);
                                  ids.insert(stageIdx - 1, id);
                                  await repo.reorderStages(ids);
                                  ref.invalidate(roadmapsListProvider);
                                  ref.invalidate(activeRoadmapSpotlightProvider);
                                } else if (val == 'move_down' &&
                                    stageIdx < roadmap.stages.length - 1) {
                                  final ids = roadmap.stages.map((s) => s.id).toList();
                                  final id = ids.removeAt(stageIdx);
                                  ids.insert(stageIdx + 1, id);
                                  await repo.reorderStages(ids);
                                  ref.invalidate(roadmapsListProvider);
                                  ref.invalidate(activeRoadmapSpotlightProvider);
                                } else if (val == 'edit') {
                                  _showAddStageDialog(roadmap.id, roadmap.stages.length, stage: stage);
                                } else if (val == 'delete') {
                                  await repo.deleteStage(stage.id);
                                  ref.invalidate(roadmapsListProvider);
                                  ref.invalidate(activeRoadmapSpotlightProvider);
                                }
                              },
                              itemBuilder: (_) => [
                                if (stageIdx > 0)
                                  const PopupMenuItem(value: 'move_up', child: Text('Move Up')),
                                if (stageIdx < roadmap.stages.length - 1)
                                  const PopupMenuItem(value: 'move_down', child: Text('Move Down')),
                                const PopupMenuItem(value: 'edit', child: Text('Rename / Edit Stage')),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete Stage', style: TextStyle(color: AppColors.softDanger)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        subtitle: stage.description.isNotEmpty
                            ? Text(
                                stage.description,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              )
                            : null,
                        children: [
                          const Divider(height: 1),
                          ...stage.topics.asMap().entries.map((topicEntry) {
                            final topicIdx = topicEntry.key;
                            final topic = topicEntry.value;
                            final statusColor = _getStatusColor(topic.status);
                            final isTopicDone = topic.status == TopicStatus.completed;

                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TopicDetailScreen(
                                      topic: topic,
                                      roadmapTitle: roadmap.title,
                                    ),
                                  ),
                                );
                              },
                              leading: GestureDetector(
                                onTap: () async {
                                  final nextStatus = isTopicDone
                                      ? TopicStatus.inProgress
                                      : TopicStatus.completed;
                                  await ref
                                      .read(roadmapRepositoryProvider)
                                      .updateTopicStatus(topic.id, nextStatus);
                                  ref.invalidate(roadmapsListProvider);
                                  ref.invalidate(activeRoadmapSpotlightProvider);
                                },
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isTopicDone
                                        ? AppColors.success
                                        : (isDark
                                            ? AppColors.darkCardElevated
                                            : AppColors.lightCardElevated),
                                    border: Border.all(
                                      color: isTopicDone
                                          ? AppColors.success
                                          : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                    ),
                                  ),
                                  child: Center(
                                    child: isTopicDone
                                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                                        : Text(
                                            '${topic.position + 1}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? AppColors.darkTextSecondary
                                                  : AppColors.lightTextSecondary,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              title: Text(
                                topic.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  decoration: isTopicDone ? TextDecoration.lineThrough : null,
                                  color: topic.status == TopicStatus.locked
                                      ? (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)
                                      : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                                ),
                              ),
                              subtitle: Text(
                                '${topic.lessons.length} lessons · ${topic.actualMinutesSpent}m spent',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      topic.status.displayName,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert_rounded, size: 16),
                                    padding: EdgeInsets.zero,
                                    onSelected: (val) async {
                                      final repo = ref.read(roadmapRepositoryProvider);
                                      if (val == 'move_up' && topicIdx > 0) {
                                        final ids = stage.topics.map((t) => t.id).toList();
                                        final id = ids.removeAt(topicIdx);
                                        ids.insert(topicIdx - 1, id);
                                        await repo.reorderTopics(ids);
                                        ref.invalidate(roadmapsListProvider);
                                        ref.invalidate(activeRoadmapSpotlightProvider);
                                      } else if (val == 'move_down' &&
                                          topicIdx < stage.topics.length - 1) {
                                        final ids = stage.topics.map((t) => t.id).toList();
                                        final id = ids.removeAt(topicIdx);
                                        ids.insert(topicIdx + 1, id);
                                        await repo.reorderTopics(ids);
                                        ref.invalidate(roadmapsListProvider);
                                        ref.invalidate(activeRoadmapSpotlightProvider);
                                      } else if (val == 'toggle_done') {
                                        await repo.updateTopicStatus(
                                          topic.id,
                                          isTopicDone ? TopicStatus.inProgress : TopicStatus.completed,
                                        );
                                        ref.invalidate(roadmapsListProvider);
                                        ref.invalidate(activeRoadmapSpotlightProvider);
                                      } else if (val == 'edit') {
                                        _showAddTopicDialog(stage.id, stage.topics.length, topic: topic);
                                      } else if (val == 'delete') {
                                        await repo.deleteTopic(topic.id);
                                        ref.invalidate(roadmapsListProvider);
                                        ref.invalidate(activeRoadmapSpotlightProvider);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'toggle_done',
                                        child: Text(isTopicDone ? 'Mark Incomplete' : 'Mark Complete'),
                                      ),
                                      if (topicIdx > 0)
                                        const PopupMenuItem(value: 'move_up', child: Text('Move Up')),
                                      if (topicIdx < stage.topics.length - 1)
                                        const PopupMenuItem(value: 'move_down', child: Text('Move Down')),
                                      const PopupMenuItem(value: 'edit', child: Text('Edit / Rename')),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete', style: TextStyle(color: AppColors.softDanger)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: TextButton.icon(
                              onPressed: () => _showAddTopicDialog(stage.id, stage.topics.length),
                              icon: const Icon(Icons.add, size: 16),
                              label: const Text('Add Topic to Stage', style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
