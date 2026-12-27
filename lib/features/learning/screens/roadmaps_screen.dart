import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/roadmap_provider.dart';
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
          final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
          final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
          final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
          final primary = Theme.of(context).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                          roadmap == null ? 'Create Learning Roadmap' : 'Edit Learning Roadmap',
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
                    controller: _titleController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Full-Stack Web Development',
                      labelText: 'Roadmap Title',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _descController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Master frontend, backend & databases',
                      labelText: 'Description',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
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
                      if (val != null) setSheetState(() => _category = val);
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
                        if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                      },
                      child: Text(roadmap == null ? 'Create Roadmap' : 'Save Changes'),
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

  Future<void> _confirmDeleteRoadmap(Roadmap roadmap) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Roadmap?'),
        content: Text('Delete "${roadmap.title}" and all its stages and topics?'),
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
      await ref.read(roadmapRepositoryProvider).deleteRoadmap(roadmap.id);
      LifeOsSync.invalidatePlan(ref);
      ref.invalidate(activeRoadmapSpotlightProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final roadmapsAsync = ref.watch(roadmapsListProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: Text('Roadmaps', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            icon: Icon(Icons.add_rounded, color: textPrimary),
            tooltip: 'New Roadmap',
            onPressed: _showCreateRoadmapDialog,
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
          if (roadmapsAsync.hasError && !roadmapsAsync.hasValue) {
            return AppEmptyState(
              icon: Icons.error_outline_rounded,
              message: 'Could not load roadmaps.',
              actionLabel: 'Retry',
              onAction: () => LifeOsSync.invalidatePlan(ref),
            );
          }
          if (!roadmapsAsync.hasValue) {
            return const Center(child: CircularProgressIndicator());
          }

          final roadmaps = roadmapsAsync.requireValue;
          if (roadmaps.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                child: AppCard(
                  child: AppEmptyState(
                    icon: Icons.route_rounded,
                    message: 'No learning roadmaps yet. Build structured paths for skills and topics.',
                    actionLabel: 'Create Roadmap',
                    onAction: _showCreateRoadmapDialog,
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
            itemCount: roadmaps.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
            itemBuilder: (context, index) {
              final roadmap = roadmaps[index];
              final total = roadmap.totalTopicsCount;
              final done = roadmap.completedTopicsCount;
              final progress = roadmap.progressPercentage;
              final pct = (progress * 100).round();
              final nextTopic = roadmap.nextAvailableTopic;
              final isComplete = total > 0 && done == total;
              final primary = Theme.of(context).colorScheme.primary;
              final ringColor = isComplete ? AppColors.success : primary;

              return AppCard(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RoadmapDetailScreen(initialRoadmap: roadmap),
                    ),
                  );
                },
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Full-height left circular progress component
                    SizedBox(
                      width: 54,
                      height: 54,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 54,
                            height: 54,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 4.5,
                              backgroundColor: border,
                              valueColor: AlwaysStoppedAnimation<Color>(ringColor),
                            ),
                          ),
                          Text(
                            '$pct%',
                            style: AppTypography.tabular(
                              AppTypography.caption(
                                color: isComplete ? completeText : textPrimary,
                              ).copyWith(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    // Right details column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  roadmap.title,
                                  style: AppTypography.title(color: textPrimary),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isComplete ? completeBg : elevated,
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                  border: Border.all(color: isComplete ? completeBorder : border),
                                ),
                                child: Text(
                                  total > 0 ? '$done/$total' : 'Start',
                                  style: AppTypography.tabular(
                                    AppTypography.caption(
                                      color: isComplete ? completeText : textPrimary,
                                    ).copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                height: 28,
                                child: PopupMenuButton<String>(
                                  icon: Icon(Icons.more_horiz_rounded, size: 18, color: textSecondary),
                                  padding: EdgeInsets.zero,
                                  iconSize: 18,
                                  onSelected: (val) async {
                                    if (val == 'edit') {
                                      _showCreateRoadmapDialog(roadmap: roadmap);
                                    } else if (val == 'delete') {
                                      await _confirmDeleteRoadmap(roadmap);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(value: 'edit', child: Text('Edit / Rename')),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete', style: TextStyle(color: AppColors.urgent)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${roadmap.category} · ${roadmap.stages.length} stage${roadmap.stages.length == 1 ? '' : 's'}',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                          if (roadmap.description.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              roadmap.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(color: textMuted),
                            ),
                          ],
                          if (nextTopic != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                Icon(Icons.play_arrow_rounded, size: 14, color: primary),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Next: ${nextTopic.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption(color: textSecondary),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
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
