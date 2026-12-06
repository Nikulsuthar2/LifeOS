import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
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
    final tasksAsync = ref.watch(allPendingTasksProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        title: const Text(
          'Eisenhower Matrix',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.4),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 22),
            tooltip: 'New Task',
            onPressed: () => CreateTaskScreen.open(context),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, 4, AppSpacing.md, AppSpacing.md),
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
                            onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q1'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuadrantDropZone(
                            code: 'Q2',
                            title: 'Schedule',
                            subtitle: 'Not Urgent & Important',
                            color: primary,
                            tasks: q2,
                            isDark: isDark,
                            onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q2'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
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
                            onDrop: (task) => _moveTaskToQuadrant(ref, task, 'q3'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _QuadrantDropZone(
                            code: 'Q4',
                            title: 'Eliminate',
                            subtitle: 'Low Priority',
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                            tasks: q4,
                            isDark: isDark,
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
  final ValueChanged<TaskItem> onDrop;

  const _QuadrantDropZone({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.tasks,
    required this.isDark,
    required this.onDrop,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<TaskItem>(
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isHovering
                  ? color
                  : (isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.lightBorder),
              width: isHovering ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Quadrant Header Strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCardElevated : const Color(0xFFF5F5FA),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          code,
                          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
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
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${tasks.length}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: color,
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
                            style: TextStyle(
                              fontSize: 11,
                              color: isHovering
                                  ? color
                                  : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                            ),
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
                                color: isDark ? AppColors.darkCardElevated : const Color(0xFFF6F6FA),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 14,
                                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                      ),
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
                                borderRadius: BorderRadius.circular(10),
                                child: chip,
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
