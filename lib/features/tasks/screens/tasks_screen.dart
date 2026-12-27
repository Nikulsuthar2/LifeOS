import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/task_provider.dart';
import '../widgets/task_calendar_view.dart';
import '../widgets/task_card.dart';
import '../widgets/task_view_sheet.dart';
import '../widgets/week_calendar_bar.dart';
import 'create_task_screen.dart';

/// Tasks workspace styled with the unified shadcn/iOS design system:
/// - Unified AppBar with iOS back button, search, calendar/inbox toggles, Settings, and 1px border
/// - Date header & Week/Month toggle at top of page above the WeekCalendarBar
/// - Native swipeable TabBar (All / Pending / Completed) with 1px bottom border
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController;
  bool _isSearching = false;
  String _searchQuery = '';
  bool _isCompletedExpanded = true;

  static const _tabFilters = ['all', 'pending', 'completed'];

  @override
  void initState() {
    super.initState();
    final initialFilter = ref.read(taskFilterProvider);
    final initialIdx = _tabFilters.indexOf(initialFilter);
    _tabController = TabController(
      length: _tabFilters.length,
      vsync: this,
      initialIndex: initialIdx >= 0 ? initialIdx : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final selectedDate = ref.watch(selectedTaskDateProvider);
    final currentFilter = ref.watch(taskFilterProvider);
    final viewMode = ref.watch(taskViewModeProvider);
    final tasksAsync = ref.watch(tasksListProvider);
    final isCalendarExpanded = ref.watch(weekCalendarExpandedProvider);

    final isInboxMode = currentFilter == 'inbox';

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
        title: _isSearching
            ? Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: TextField(
                        controller: _searchController,
                        autofocus: true,
                        style: AppTypography.body(color: textPrimary).copyWith(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: elevated,
                          hintText: 'Search tasks...',
                          hintStyle: AppTypography.caption(color: textMuted),
                          prefixIcon: Icon(Icons.search_rounded, size: 18, color: textMuted),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 16),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            borderSide: BorderSide(color: border),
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
                    child: Text(
                      'Cancel',
                      style: AppTypography.caption(color: primary).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              )
            : Text(
                isInboxMode ? 'Inbox' : 'Tasks',
                style: AppTypography.title(color: textPrimary),
              ),
        actions: [
          if (!_isSearching) ...[
            IconButton(
              icon: Icon(Icons.search_rounded, size: 21, color: textSecondary),
              tooltip: 'Search tasks',
              onPressed: () => setState(() => _isSearching = true),
            ),
            IconButton(
              icon: Icon(
                viewMode == TaskViewMode.list
                    ? Icons.calendar_month_outlined
                    : Icons.format_list_bulleted_rounded,
                size: 21,
                color: viewMode == TaskViewMode.calendar ? primary : textSecondary,
              ),
              tooltip: viewMode == TaskViewMode.list ? 'Switch to Calendar View' : 'Switch to List View',
              onPressed: () => ref.read(taskViewModeProvider.notifier).toggle(),
            ),
            IconButton(
              icon: Icon(
                isInboxMode ? Icons.today_outlined : Icons.inbox_outlined,
                size: 21,
                color: isInboxMode ? primary : textSecondary,
              ),
              tooltip: isInboxMode ? 'View Calendar Days' : 'View Inbox',
              onPressed: () {
                ref.read(taskFilterProvider.notifier).setFilter(isInboxMode ? 'all' : 'inbox');
              },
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
        ],
      ),
      body: viewMode == TaskViewMode.calendar
          ? const TaskCalendarView()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Top Date Label (tappable to expand/collapse calendar) + inline Today & arrows
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                    AppSpacing.screenHorizontal,
                    AppSpacing.sm,
                  ),
                  child: isInboxMode
                      ? Text(
                          'All Inbox Tasks',
                          style: AppTypography.title(color: textPrimary).copyWith(fontSize: 16),
                        )
                      : Builder(
                          builder: (context) {
                            final now = DateTime.now();
                            final today = DateTime(now.year, now.month, now.day);
                            final isToday = selectedDate.year == today.year &&
                                selectedDate.month == today.month &&
                                selectedDate.day == today.day;

                            return Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    key: const Key('tasks_calendar_toggle'),
                                    onTap: () =>
                                        ref.read(weekCalendarExpandedProvider.notifier).toggle(),
                                    borderRadius: BorderRadius.circular(AppRadius.sm),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _formatDayHeader(selectedDate),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.title(color: textPrimary)
                                                  .copyWith(fontSize: 16),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            isCalendarExpanded
                                                ? Icons.keyboard_arrow_up_rounded
                                                : Icons.keyboard_arrow_down_rounded,
                                            size: 20,
                                            color: textSecondary,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (!isToday)
                                  GestureDetector(
                                    onTap: () =>
                                        ref.read(selectedTaskDateProvider.notifier).jumpToToday(),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primary.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(AppRadius.pill),
                                        border: Border.all(
                                          color: primary.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        'Today',
                                        style: AppTypography.caption(color: primary).copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (isCalendarExpanded) ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: Icon(Icons.chevron_left, size: 20, color: textSecondary),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    tooltip: 'Previous Month',
                                    onPressed: () {
                                      final prev = DateTime(
                                        selectedDate.year,
                                        selectedDate.month - 1,
                                        1,
                                      );
                                      ref.read(selectedTaskDateProvider.notifier).setDate(prev);
                                    },
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.chevron_right, size: 20, color: textSecondary),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                    tooltip: 'Next Month',
                                    onPressed: () {
                                      final next = DateTime(
                                        selectedDate.year,
                                        selectedDate.month + 1,
                                        1,
                                      );
                                      ref.read(selectedTaskDateProvider.notifier).setDate(next);
                                    },
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                ),

                // 2. Calendar Bar aligned directly with page padding (no outer card)
                if (!isInboxMode)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.xs),
                    child: WeekCalendarBar(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
                    ),
                  ),

                // 3. Native Swipeable TabBar (All / Pending / Completed) with 1px bottom border
                if (!isInboxMode) ...[
                  TabBar(
                    controller: _tabController,
                    dividerColor: Colors.transparent,
                    indicatorColor: primary,
                    indicatorWeight: 2,
                    labelColor: textPrimary,
                    unselectedLabelColor: textSecondary,
                    labelStyle: AppTypography.caption(color: textPrimary).copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: AppTypography.caption(color: textSecondary),
                    tabs: const [
                      Tab(height: 42, text: 'All'),
                      Tab(height: 42, text: 'Pending'),
                      Tab(height: 42, text: 'Completed'),
                    ],
                  ),
                  Container(height: 1, color: border),
                ],

                // 4. Task List / TabBarView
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

                      final pendingTasks = filtered.where((t) => !t.isCompleted).toList()
                        ..sort((a, b) {
                          if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
                          if (a.scheduledTime != null && b.scheduledTime != null) {
                            return a.scheduledTime!.compareTo(b.scheduledTime!);
                          }
                          if (a.scheduledTime != null) return -1;
                          if (b.scheduledTime != null) return 1;
                          return 0;
                        });
                      final completedTasks = filtered.where((t) => t.isCompleted).toList();

                      if (isInboxMode) {
                        if (filtered.isEmpty) {
                          return _buildEmptyState(context, isInboxMode: true, selectedDate: selectedDate);
                        }
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.md,
                            AppSpacing.screenHorizontal,
                            104,
                          ),
                          children: [
                            if (pendingTasks.isNotEmpty) ...[
                              _buildSectionLabel('PENDING (${pendingTasks.length})', textMuted),
                              ...pendingTasks.map(
                                (task) => TaskCard(
                                  task: task,
                                  onTap: () => TaskViewSheet.show(context, task),
                                ),
                              ),
                            ],
                            if (completedTasks.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              _buildSectionLabel('COMPLETED (${completedTasks.length})', textMuted),
                              ...completedTasks.map(
                                (task) => TaskCard(
                                  task: task,
                                  onTap: () => TaskViewSheet.show(context, task),
                                ),
                              ),
                            ],
                          ],
                        );
                      }

                      return TabBarView(
                        controller: _tabController,
                        children: [
                          // All Tab
                          filtered.isEmpty
                              ? _buildEmptyState(context, isInboxMode: false, selectedDate: selectedDate)
                              : ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.screenHorizontal,
                                    AppSpacing.md,
                                    AppSpacing.screenHorizontal,
                                    104,
                                  ),
                                  children: [
                                    if (pendingTasks.isNotEmpty) ...[
                                      _buildSectionLabel('PENDING (${pendingTasks.length})', textMuted),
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
                                        onTap: () => setState(
                                          () => _isCompletedExpanded = !_isCompletedExpanded,
                                        ),
                                        borderRadius: BorderRadius.circular(AppRadius.sm),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          child: Row(
                                            children: [
                                              Text(
                                                'COMPLETED (${completedTasks.length})',
                                                style: AppTypography.caption(color: textMuted).copyWith(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.8,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Icon(
                                                _isCompletedExpanded
                                                    ? Icons.keyboard_arrow_up_rounded
                                                    : Icons.keyboard_arrow_down_rounded,
                                                size: 18,
                                                color: textMuted,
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
                                ),
                          // Pending Tab
                          pendingTasks.isEmpty
                              ? _buildEmptyState(context, isInboxMode: false, selectedDate: selectedDate)
                              : ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.screenHorizontal,
                                    AppSpacing.md,
                                    AppSpacing.screenHorizontal,
                                    104,
                                  ),
                                  children: pendingTasks
                                      .map(
                                        (task) => TaskCard(
                                          task: task,
                                          onTap: () => TaskViewSheet.show(context, task),
                                        ),
                                      )
                                      .toList(),
                                ),
                          // Completed Tab
                          completedTasks.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                                    child: AppCard(
                                      child: AppEmptyState(
                                        icon: Icons.check_circle_outline_rounded,
                                        message: 'No completed tasks for this day yet.',
                                        actionLabel: 'Add Task',
                                        onAction: () => CreateTaskScreen.open(
                                          context,
                                          initialDate: selectedDate,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : ListView(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppSpacing.screenHorizontal,
                                    AppSpacing.md,
                                    AppSpacing.screenHorizontal,
                                    104,
                                  ),
                                  children: completedTasks
                                      .map(
                                        (task) => TaskCard(
                                          task: task,
                                          onTap: () => TaskViewSheet.show(context, task),
                                        ),
                                      )
                                      .toList(),
                                ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context, {
    required bool isInboxMode,
    required DateTime selectedDate,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        100,
      ),
      child: AppCard(
        child: AppEmptyState(
          icon: isInboxMode ? Icons.inbox_rounded : Icons.calendar_today_rounded,
          message: isInboxMode
              ? 'Inbox is empty. Capture unscheduled thoughts or action items.'
              : 'No tasks for this day. Plan ahead or take a breather.',
          actionLabel: 'Add Task',
          onAction: () => CreateTaskScreen.open(
            context,
            initialDate: isInboxMode ? null : selectedDate,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, Color textMuted) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, top: 4),
      child: Text(
        label,
        style: AppTypography.caption(color: textMuted).copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
