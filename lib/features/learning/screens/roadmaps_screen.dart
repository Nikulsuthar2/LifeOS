import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/roadmap_provider.dart';
import '../../skills/screens/skills_screen.dart';
import 'roadmap_detail_screen.dart';

class RoadmapsScreen extends ConsumerStatefulWidget {
  const RoadmapsScreen({super.key});

  @override
  ConsumerState<RoadmapsScreen> createState() => _RoadmapsScreenState();
}

class _RoadmapsScreenState extends ConsumerState<RoadmapsScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _category = 'Tech';

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _showCreateRoadmapDialog({Roadmap? roadmap}) {
    _titleController.text = roadmap?.title ?? '';
    _descController.text = roadmap?.description ?? '';
    _category = roadmap?.category ?? 'Tech';

    const categories = ['Tech', 'AI/ML', 'Design', 'Business', 'Language'];
    if (!categories.contains(_category)) {
      _category = 'Tech';
    }

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final primary = Theme.of(context).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;

          return AlertDialog(
            title: Text(roadmap == null ? 'Create Learning Roadmap' : 'Edit Learning Roadmap'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _titleController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Full-Stack Web Development',
                    labelText: 'Roadmap Title',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Master frontend, backend & databases',
                    labelText: 'Description',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'Tech', child: Text('Tech & Software')),
                    DropdownMenuItem(value: 'AI/ML', child: Text('AI & Machine Learning')),
                    DropdownMenuItem(value: 'Design', child: Text('Design & UI/UX')),
                    DropdownMenuItem(value: 'Business', child: Text('Business & Systems')),
                    DropdownMenuItem(value: 'Language', child: Text('Language & Writing')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => _category = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('Cancel')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: primary, foregroundColor: onPrimary),
                onPressed: () async {
                  final title = _titleController.text.trim();
                  if (title.isEmpty) return;

                  final repo = ref.read(roadmapRepositoryProvider);
                  if (roadmap == null) {
                    final newRoadmap = Roadmap(
                      id: const Uuid().v4(),
                      title: title,
                      description: _descController.text.trim(),
                      category: _category,
                      color: 0xFF6366F1,
                      status: 'active',
                    );
                    await repo.insertRoadmap(newRoadmap);
                  } else {
                    await repo.updateRoadmap(
                      roadmap.copyWith(
                        title: title,
                        description: _descController.text.trim(),
                        category: _category,
                      ),
                    );
                  }

                  _titleController.clear();
                  _descController.clear();
                  ref.invalidate(roadmapsListProvider);
                  ref.invalidate(activeRoadmapSpotlightProvider);
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                },
                child: Text(roadmap == null ? 'Create Roadmap' : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roadmapsAsync = ref.watch(roadmapsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Roadmaps'),
        actions: [
          IconButton(
            icon: const Icon(Icons.hub_rounded),
            tooltip: 'Polymath Skills Matrix',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (ctx) => const SkillsScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New Roadmap',
            onPressed: _showCreateRoadmapDialog,
          ),
        ],
      ),
      body: roadmapsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (roadmaps) {
          if (roadmaps.isEmpty) {
            return EmptyState(
              icon: Icons.school_outlined,
              title: 'No Learning Roadmaps Yet',
              message: 'Build structured, sequential roadmaps for programming, languages, or complex skills.',
              buttonText: 'Create Roadmap',
              onButtonPressed: _showCreateRoadmapDialog,
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            itemCount: roadmaps.length,
            itemBuilder: (context, index) {
              final roadmap = roadmaps[index];
              final progress = roadmap.progressPercentage;
              final nextTopic = roadmap.nextAvailableTopic;
              final roadmapColor = Color(roadmap.color);

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: CosmicCard(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RoadmapDetailScreen(initialRoadmap: roadmap),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: roadmapColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              roadmap.category,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: roadmapColor,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(progress * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: roadmapColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded, size: 18),
                            padding: EdgeInsets.zero,
                            onSelected: (val) async {
                              if (val == 'edit') {
                                _showCreateRoadmapDialog(roadmap: roadmap);
                              } else if (val == 'delete') {
                                await ref.read(roadmapRepositoryProvider).deleteRoadmap(roadmap.id);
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
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          CosmicProgressRing(
                            progress: progress,
                            size: 48,
                            strokeWidth: 4.5,
                            gradientColors: [roadmapColor, roadmapColor.withValues(alpha: 0.7)],
                            center: Text(
                              '${(progress * 100).round()}%',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  roadmap.title,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                ),
                                if (roadmap.description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    roadmap.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          valueColor: AlwaysStoppedAnimation<Color>(roadmapColor),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nextTopic != null
                                  ? 'Next: ${nextTopic.title}'
                                  : '${roadmap.stages.length} Stages · ${roadmap.totalTopicsCount} Topics',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: nextTopic != null
                                    ? Theme.of(context).colorScheme.primary
                                    : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 12),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
