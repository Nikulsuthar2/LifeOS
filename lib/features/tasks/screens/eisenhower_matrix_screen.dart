import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/task_provider.dart';
import '../widgets/task_view_sheet.dart';
import 'create_task_screen.dart';

/// Full-screen 4-Quadrant Eisenhower Matrix with drag-and-drop across all pending tasks.
/// Quadrants default to priority if no custom quadrant is set, and persist custom quadrant moves in SQLite.
class EisenhowerMatrixScreen extends ConsumerWidget {
  const EisenhowerMatrixScreen({super.key});

  Future<void> _moveTaskToQuadrant(
    WidgetRef ref,
    TaskItem task,
    String targetQuadrant,
  ) async {
    if (task.resolvedQuadrant == targetQuadrant) return;
    final updated = task.copyWith(
      eisenhowerQuadrant: targetQuadrant,
      updatedAt: DateTime.now(),
    );
    await ref.read(taskRepositoryProvider).updateTask(updated);
    ref.invalidate(allPendingTasksProvider);
    ref.invalidate(tasksListProvider);
    ref.invalidate(calendarTasksProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final tasksAsync = ref.watch(allPendingTasksProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textPrimary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text('Eisenhower Matrix', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            icon: Icon(Icons.add_rounded, size: 22, color: textPrimary),
            tooltip: 'New Task',
            onPressed: () => CreateTaskScreen.open(context),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, size: 21, color: textSecondary),
            tooltip: 'Settings',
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
      body: SafeArea(
        child: tasksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (activeTasks) {
            final q1 = activeTasks.where((t) => t.resolvedQuadrant == 'q1').toList();
            final q2 = activeTasks.where((t) => t.resolvedQuadrant == 'q2').toList();
            final q3 = activeTasks.where((t) => t.resolvedQuadrant == 'q3').toList();
            final q4 = activeTasks.where((t) => t.resolvedQuadrant == 'q4').toList();

            return Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuadrantDropZone(
                          code: 'Q1',
                          title: 'Do First',
                          subtitle: 'Urgent & Important',
                          color: AppColors.softDanger,
                          tasks: q1,
                          isDark: isDark,
                          showRightBorder: true,
                          showBottomBorder: true,
                          onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q1'),
                        ),
                      ),
                      Expanded(
                        child: _QuadrantDropZone(
                          code: 'Q2',
                          title: 'Schedule',
                          subtitle: 'Not Urgent & Important',
                          color: primary,
                          tasks: q2,
                          isDark: isDark,
                          showRightBorder: false,
                          showBottomBorder: true,
                          onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q2'),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _QuadrantDropZone(
                          code: 'Q3',
                          title: 'Delegate',
                          subtitle: 'Urgent, Low Impact',
                          color: AppColors.warning,
                          tasks: q3,
                          isDark: isDark,
                          showRightBorder: true,
                          showBottomBorder: false,
                          onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q3'),
                        ),
                      ),
                      Expanded(
                        child: _QuadrantDropZone(
                          code: 'Q4',
                          title: 'Eliminate',
                          subtitle: 'Low Priority',
                          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          tasks: q4,
                          isDark: isDark,
                          showRightBorder: false,
                          showBottomBorder: false,
                          onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q4'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QuadrantDropZone extends StatelessWidget {
  final String code;
  final String title;
  final String subtitle;
  final Color color;
  final List<TaskItem> tasks;
  final bool isDark;
  final bool showRightBorder;
  final bool showBottomBorder;
  final ValueChanged<TaskItem> onDrop;

  const _QuadrantDropZone({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.tasks,
    required this.isDark,
    required this.showRightBorder,
    required this.showBottomBorder,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<TaskItem>(
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
        final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: isHovering ? color.withValues(alpha: 0.06) : surface,
            borderRadius: BorderRadius.zero,
            border: Border(
              right: showRightBorder ? BorderSide(color: border) : BorderSide.none,
              bottom: showBottomBorder ? BorderSide(color: border) : BorderSide.none,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
                // Quadrant Header Strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: elevated,
                    border: Border(bottom: BorderSide(color: border)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text(
                          code,
                          style: AppTypography.tabular(
                            AppTypography.caption(color: color)
                                .copyWith(fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(color: textPrimary)
                                  .copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption(color: textMuted)
                                  .copyWith(fontSize: 9.5),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${tasks.length}',
                        style: AppTypography.tabular(
                          AppTypography.caption(color: color)
                              .copyWith(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),

                // Draggable Task List
                Expanded(
                  child: tasks.isEmpty
                      ? Center(
                          child: Text(
                            isHovering ? 'Drop here' : 'Drag tasks here',
                            style: AppTypography.caption(
                              color: isHovering ? color : textMuted,
                            ).copyWith(fontSize: 11),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(8),
                          itemCount: tasks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 6),
                          itemBuilder: (context, idx) {
                            final task = tasks[idx];
                            final chip = Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                              decoration: BoxDecoration(
                                color: elevated,
                                borderRadius: BorderRadius.circular(AppRadius.inner),
                                border: Border.all(color: border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 14,
                                    color: textMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption(color: textPrimary)
                                          .copyWith(fontSize: 11.5, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            );

                            return LongPressDraggable<TaskItem>(
                              data: task,
                              delay: const Duration(milliseconds: 120),
                              feedback: Material(
                                color: Colors.transparent,
                                child: SizedBox(
                                  width: 170,
                                  child: Opacity(opacity: 0.92, child: chip),
                                ),
                              ),
                              childWhenDragging: Opacity(opacity: 0.35, child: chip),
                              child: InkWell(
                                onTap: () => TaskViewSheet.show(context, task),
                                borderRadius: BorderRadius.circular(AppRadius.inner),
                                child: chip,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      );
    }
  }
