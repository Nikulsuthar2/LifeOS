import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/task_provider.dart';
import '../widgets/task_calendar_view.dart';
import '../widgets/task_card.dart';
import '../widgets/task_view_sheet.dart';
import '../widgets/week_calendar_bar.dart';
import 'create_task_screen.dart';

/// Cosmic Midnight Indigo Tasks workspace for Life OS.
/// - Styled WeekCalendarBar inside CosmicCard
/// - Fixed Today's Progress summary card at the top
/// - Non-chip CosmicSegmentedTabs for All / Pending / Completed
/// - Manual button to expand/collapse WeekCalendarBar
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  String _searchQuery = '';
  bool _isCompletedExpanded = true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDayHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    final diff = target.difference(today).inDays;
    final formatted = DateFormat('EEEE, MMM d').format(date);

    if (diff == 0) return 'Today · $formatted';
    if (diff == 1) return 'Tomorrow · $formatted';
    if (diff == -1) return 'Yesterday · $formatted';
    return formatted;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final selectedDate = ref.watch(selectedTaskDateProvider);
    final currentFilter = ref.watch(taskFilterProvider);
    final viewMode = ref.watch(taskViewModeProvider);
    final tasksAsync = ref.watch(tasksListProvider);
    final metricsAsync = ref.watch(selectedDateTaskMetricsProvider);
    final isCalendarExpanded = ref.watch(weekCalendarExpandedProvider);

    final isInboxMode = currentFilter == 'inbox';
    final totalCount = metricsAsync.value?['total'] ?? 0;
    final doneCount = metricsAsync.value?['completed'] ?? 0;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        elevation: 0,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: _isSearching
            ? Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: isDark ? AppColors.darkCardElevated : const Color(0xFFF0F0F4),
                          hintText: 'Search tasks...',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                              width: 0.8,
                            ),
                          ),
                        ),
                        onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isSearching = false;
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                    child: Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, color: primary)),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_circle_rounded, size: 17, color: primary),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isInboxMode ? 'Inbox' : 'Tasks',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
        actions: [
          if (!_isSearching) ...[
            IconButton(
              icon: const Icon(Icons.search_rounded, size: 22),
              tooltip: 'Search tasks',
              onPressed: () => setState(() => _isSearching = true),
            ),
            IconButton(
              icon: Icon(
                viewMode == TaskViewMode.list
                    ? Icons.calendar_month_rounded
                    : Icons.format_list_bulleted_rounded,
                size: 22,
                color: viewMode == TaskViewMode.calendar ? primary : null,
              ),
              tooltip: viewMode == TaskViewMode.list ? 'Switch to Calendar View' : 'Switch to List View',
              onPressed: () => ref.read(taskViewModeProvider.notifier).toggle(),
            ),
            IconButton(
              icon: Icon(
                isInboxMode ? Icons.today_rounded : Icons.inbox_rounded,
                size: 22,
                color: isInboxMode ? primary : null,
              ),
              tooltip: isInboxMode ? 'View Calendar Days' : 'View Inbox',
              onPressed: () {
                ref.read(taskFilterProvider.notifier).setFilter(isInboxMode ? 'all' : 'inbox');
              },
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: viewMode == TaskViewMode.calendar
          ? const TaskCalendarView()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Fixed Top Progress Card (Above WeekBar, always shows All done/total)
                if (!isInboxMode && totalCount > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, AppSpacing.lg, 10),
                    child: CosmicBannerCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          CosmicProgressRing(
                            progress: totalCount > 0 ? doneCount / totalCount : 0.0,
                            size: 50,
                            strokeWidth: 5.5,
                            gradientColors: const [Color(0xFF34D399), AppColors.cosmicIndigo],
                            center: Text(
                              '$doneCount/$totalCount',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Today's Progress",
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  doneCount == totalCount
                                      ? 'All tasks completed!'
                                      : 'Keep going! ${totalCount - doneCount} remaining.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // 2. Styled Week / Month Calendar Bar inside CosmicCard
                if (!isInboxMode)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 0),
                    child: CosmicCard(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      borderRadius: 18,
                      child: const WeekCalendarBar(),
                    ),
                  ),

                // 3. Day Header + Manual Expand/Collapse Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 12, AppSpacing.lg, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isInboxMode
                              ? 'ALL INBOX TASKS'
                              : _formatDayHeader(selectedDate).toUpperCase(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                        ),
                      ),
                      if (!isInboxMode)
                        InkWell(
                          onTap: () => ref.read(weekCalendarExpandedProvider.notifier).toggle(),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCardElevated : const Color(0xFFEAEAEE),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isCalendarExpanded ? 'Week' : 'Month',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  isCalendarExpanded
                                      ? Icons.unfold_less_rounded
                                      : Icons.unfold_more_rounded,
                                  size: 14,
                                  color: primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 4. Non-Chip Segmented Tab Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
                  child: CosmicSegmentedTabs<String>(
                    items: const ['all', 'pending', 'completed'],
                    selected: (currentFilter == 'all' || currentFilter == 'pending' || currentFilter == 'completed')
                        ? currentFilter
                        : 'all',
                    labelBuilder: (val) {
                      switch (val) {
                        case 'pending':
                          return 'Pending';
                        case 'completed':
                          return 'Completed';
                        default:
                          return 'All';
                      }
                    },
                    onSelected: (val) => ref.read(taskFilterProvider.notifier).setFilter(val),
                  ),
                ),

                // 5. Task List
                Expanded(
                  child: tasksAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    error: (err, _) => Center(child: Text('Error: $err')),
                    data: (tasks) {
                      final filtered = tasks.where((t) {
                        if (_searchQuery.isEmpty) return true;
                        return t.title.toLowerCase().contains(_searchQuery) ||
                            t.description.toLowerCase().contains(_searchQuery);
                      }).toList();

                      if (filtered.isEmpty) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 100),
                          child: SizedBox(
                            height: 340,
                            child: EmptyState(
                              icon: isInboxMode ? Icons.inbox_rounded : Icons.calendar_today_rounded,
                              title: isInboxMode ? 'Inbox is empty' : 'No tasks for this day',
                              message: isInboxMode
                                  ? 'Capture unscheduled thoughts, ideas, or action items.'
                                  : 'Plan ahead or take a well-deserved break.',
                              buttonText: 'Add Task',
                              onButtonPressed: () => CreateTaskScreen.open(
                                context,
                                initialDate: isInboxMode ? null : selectedDate,
                              ),
                            ),
                          ),
                        );
                      }

                      final pendingTasks = filtered.where((t) => !t.isCompleted).toList();
                      final completedTasks = filtered.where((t) => t.isCompleted).toList();

                      pendingTasks.sort((a, b) {
                        if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
                        if (a.scheduledTime != null && b.scheduledTime != null) {
                          return a.scheduledTime!.compareTo(b.scheduledTime!);
                        }
                        if (a.scheduledTime != null) return -1;
                        if (b.scheduledTime != null) return 1;
                        return 0;
                      });

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 104),
                        children: [
                          if (currentFilter == 'pending') ...[
                            _buildTaskList(pendingTasks, 'No pending tasks', isDark),
                          ] else if (currentFilter == 'completed') ...[
                            _buildTaskList(completedTasks, 'No completed tasks', isDark),
                          ] else ...[
                            if (pendingTasks.isNotEmpty) ...[
                              _buildSectionLabel('PENDING (${pendingTasks.length})', isDark),
                              ...pendingTasks.map(
                                (task) => TaskCard(
                                  task: task,
                                  onTap: () => TaskViewSheet.show(context, task),
                                ),
                              ),
                            ],
                            if (completedTasks.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              InkWell(
                                onTap: () => setState(() => _isCompletedExpanded = !_isCompletedExpanded),
                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Row(
                                    children: [
                                      Text(
                                        'COMPLETED (${completedTasks.length})',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.8,
                                          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        _isCompletedExpanded
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (_isCompletedExpanded)
                                ...completedTasks.map(
                                  (task) => TaskCard(
                                    task: task,
                                    onTap: () => TaskViewSheet.show(context, task),
                                  ),
                                ),
                            ],
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionLabel(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, top: 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
        ),
      ),
    );
  }

  Widget _buildTaskList(List<TaskItem> tasks, String emptyText, bool isDark) {
    if (tasks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            emptyText,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
        ),
      );
    }
    return Column(
      children: tasks
          .map(
            (task) => TaskCard(
              task: task,
              onTap: () => TaskViewSheet.show(context, task),
            ),
          )
          .toList(),
    );
  }
}
