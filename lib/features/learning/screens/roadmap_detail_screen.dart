import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/cosmic_widgets.dart';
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

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final primary = Theme.of(ctx).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;
          return AlertDialog(
            title: const Text('Edit Roadmap'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Roadmap Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 12),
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
                    if (val != null) setDialogState(() => category = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: onPrimary),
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
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                },
                child: const Text('Save'),
              ),
            ],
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

        return Scaffold(
          appBar: AppBar(
            title: Text(roadmap.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: 'Edit Roadmap',
                onPressed: () => _showEditRoadmapDialog(roadmap),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Add Stage',
                onPressed: () => _showAddStageDialog(roadmap.id, roadmap.stages.length),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Overview Banner Card
                CosmicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CosmicProgressRing(
                            progress: progress,
                            size: 56,
                            strokeWidth: 5,
                            gradientColors: [Color(roadmap.color), Color(roadmap.color).withValues(alpha: 0.7)],
                            center: Text(
                              '${(progress * 100).round()}%',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Color(roadmap.color).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    roadmap.category,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(roadmap.color),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '$completedTopics of $totalTopics topics completed',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                ),
                                Text(
                                  '${roadmap.stages.length} Stages',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (roadmap.description.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          roadmap.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Stages & Topics Accordion
                Text(
                  'Learning Stages',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                ...roadmap.stages.map((stage) {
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
                                if (val == 'edit') {
                                  _showAddStageDialog(roadmap.id, roadmap.stages.length, stage: stage);
                                } else if (val == 'delete') {
                                  await ref.read(roadmapRepositoryProvider).deleteStage(stage.id);
                                  ref.invalidate(roadmapsListProvider);
                                  ref.invalidate(activeRoadmapSpotlightProvider);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Rename / Edit Stage')),
                                PopupMenuItem(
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
                          ...stage.topics.map((topic) {
                            final statusColor = _getStatusColor(topic.status);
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
                              leading: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: topic.status == TopicStatus.completed
                                      ? AppColors.success
                                      : (isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated),
                                  border: Border.all(
                                    color: topic.status == TopicStatus.completed
                                        ? AppColors.success
                                        : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                  ),
                                ),
                                child: Center(
                                  child: topic.status == TopicStatus.completed
                                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                                      : Text(
                                          '${topic.position + 1}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                          ),
                                        ),
                                ),
                              ),
                              title: Text(
                                topic.title,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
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
                                      if (val == 'edit') {
                                        _showAddTopicDialog(stage.id, stage.topics.length, topic: topic);
                                      } else if (val == 'delete') {
                                        await ref.read(roadmapRepositoryProvider).deleteTopic(topic.id);
                                        ref.invalidate(roadmapsListProvider);
                                        ref.invalidate(activeRoadmapSpotlightProvider);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'edit', child: Text('Edit / Rename')),
                                      PopupMenuItem(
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
