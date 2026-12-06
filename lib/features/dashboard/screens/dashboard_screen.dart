import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/roadmap.dart';
import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../../../shared/shell/main_navigation_shell.dart';
import '../../gamification/widgets/unified_life_score_heatmap_card.dart';
import '../../learning/providers/roadmap_provider.dart';
import '../../learning/screens/roadmap_detail_screen.dart';
import '../../learning/screens/roadmaps_screen.dart';
import '../../routine/providers/routine_provider.dart';
import '../../routine/screens/routine_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../../tasks/widgets/task_view_sheet.dart';
import '../../track/focus/providers/focus_provider.dart';
import '../../track/habits/providers/habit_provider.dart';
import '../widgets/dashboard_modules_drawer.dart';

/// Cosmic Midnight Indigo Home / Dashboard for Life OS.
/// Features a side drawer for all LifeOS modules and unified header-in-card sections.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  Future<void> _toggleTaskComplete(TaskItem task) async {
    final repo = ref.read(taskRepositoryProvider);
    await repo.toggleTaskCompletion(task.id, !task.isCompleted);
    ref.invalidate(tasksListProvider);
    ref.invalidate(topPrioritiesProvider);
    ref.invalidate(todayRemainingTasksProvider);
    ref.invalidate(todayTaskMetricsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final now = DateTime.now();
    final dateStr = DateFormat('EEE, MMM d · EEEE').format(now);

    final taskMetricsAsync = ref.watch(todayTaskMetricsProvider);
    final focusMinutesAsync = ref.watch(todayFocusMinutesProvider);
    final habitMetricsAsync = ref.watch(todayHabitMetricsProvider);
    final topPrioritiesAsync = ref.watch(topPrioritiesProvider);
    final remainingTasksAsync = ref.watch(todayRemainingTasksProvider);
    final activeRoadmapAsync = ref.watch(activeRoadmapSpotlightProvider);
    final allRoadmapsAsync = ref.watch(roadmapsListProvider);
    final habitsListAsync = ref.watch(habitsListProvider);
    final todayRoutineAsync = ref.watch(todayRoutineBlocksProvider);

    final tasksCompleted = taskMetricsAsync.value?['completed'] ?? 0;
    final tasksTotal = taskMetricsAsync.value?['total'] ?? 0;
    final focusMinutes = focusMinutesAsync.value ?? 0;
    final habitsCompleted = habitMetricsAsync.value?['completed'] ?? 0;
    final habitsTotal = habitMetricsAsync.value?['total'] ?? 0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      drawer: const DashboardModulesDrawer(),
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: () async {
            ref.invalidate(todayTaskMetricsProvider);
            ref.invalidate(todayFocusMinutesProvider);
            ref.invalidate(todayHabitMetricsProvider);
            ref.invalidate(topPrioritiesProvider);
            ref.invalidate(todayRemainingTasksProvider);
            ref.invalidate(activeRoadmapSpotlightProvider);
            ref.invalidate(roadmapsListProvider);
            ref.invalidate(habitsListProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 104),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Atmospheric Night Mountain Greeting Header (No Quick Capture)
                CosmicAtmosphericHeader(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () => _scaffoldKey.currentState?.openDrawer(),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Icon(
                                  Icons.menu_rounded,
                                  size: 24,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            LifeOsLogoMark(size: 24, color: primary),
                            const SizedBox(width: 9),
                            Text(
                              'Life OS',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_getGreeting()} 👋',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Make today count, one step at a time.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 2. Unified 3-Metric Summary Pill Card
                      _buildUnifiedSummaryCard(
                        tasksCompleted: tasksCompleted,
                        tasksTotal: tasksTotal,
                        focusMinutes: focusMinutes,
                        habitsCompleted: habitsCompleted,
                        habitsTotal: habitsTotal,
                        primary: primary,
                        isDark: isDark,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // 3. Unified Top Priority Card (Due Today -> Tasks tab)
                      _buildTopPrioritySectionCard(
                        prioritiesAsync: topPrioritiesAsync,
                        primary: primary,
                        isDark: isDark,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // 4. Upcoming Schedule (Remaining incomplete tasks for today)
                      _buildUpcomingTasksSectionCard(
                        remainingTasksAsync: remainingTasksAsync,
                        topPriorities: topPrioritiesAsync.value ?? const [],
                        primary: primary,
                        isDark: isDark,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      
                      // 5. Today's Habits Card (Directly after KPI bar, always visible)
                      _buildHabitsSectionCard(
                        habitsAsync: habitsListAsync,
                        primary: primary,
                        isDark: isDark,
                      ),
                      const SizedBox(height: AppSpacing.md),


                      // 5b. Today's Routine Card
                      todayRoutineAsync.when(
                        data: (blocks) {
                          if (blocks.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: _buildTodayRoutineSectionCard(blocks, primary, isDark),
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                      ),

                      // 6. Unified Learning Progress Card (Shows up to 2 roadmaps; both open RoadmapDetailScreen)
                      activeRoadmapAsync.when(
                        data: (spotlight) {
                          final allRoadmaps = allRoadmapsAsync.value ?? [];
                          if (spotlight == null && allRoadmaps.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          final primaryRoadmap = spotlight?['roadmap'] as Roadmap? ?? allRoadmaps.first;
                          final primaryTopic = spotlight?['topic'] as Topic?;
                          final secondaryRoadmaps = allRoadmaps
                              .where((r) => r.id != primaryRoadmap.id)
                              .take(1)
                              .toList();

                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.md),
                            child: _buildLearningProgressSectionCard(
                              primaryRoadmap: primaryRoadmap,
                              primaryTopic: primaryTopic,
                              secondaryRoadmap: secondaryRoadmaps.isNotEmpty ? secondaryRoadmaps.first : null,
                              primary: primary,
                              isDark: isDark,
                            ),
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                      ),

                      // 7. Unified Life Score Heatmap
                      const UnifiedLifeScoreHeatmapCard(),
                      const SizedBox(height: AppSpacing.md),

                      // 8. Cosmic Quote Footer Banner
                      CosmicBannerCard(
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.auto_awesome_rounded, color: AppColors.warning, size: 18),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Small steps every day lead to big changes.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnifiedSummaryCard({
    required int tasksCompleted,
    required int tasksTotal,
    required int focusMinutes,
    required int habitsCompleted,
    required int habitsTotal,
    required Color primary,
    required bool isDark,
  }) {
    final taskRatio = tasksTotal > 0 ? tasksCompleted / tasksTotal : 0.0;
    return CosmicCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      borderRadius: 20,
      child: Row(
        children: [
          Expanded(
            child: _buildKpiSlot(
              leading: CosmicProgressRing(
                progress: taskRatio,
                size: 38,
                strokeWidth: 4,
                gradientColors: [AppColors.cosmicIndigoGlow, primary],
                center: Icon(Icons.check_rounded, size: 15, color: primary),
              ),
              value: '$tasksCompleted / $tasksTotal',
              label: 'Tasks done',
              isDark: isDark,
            ),
          ),
          _buildKpiDivider(isDark),
          Expanded(
            child: _buildKpiSlot(
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.schedule_rounded, size: 15, color: primary),
              ),
              value: '$focusMinutes min',
              label: 'Focus time',
              isDark: isDark,
            ),
          ),
          _buildKpiDivider(isDark),
          Expanded(
            child: _buildKpiSlot(
              leading: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_fire_department_rounded, size: 16, color: AppColors.warning),
              ),
              value: '$habitsCompleted / $habitsTotal',
              label: 'Habits done',
              isDark: isDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiDivider(bool isDark) {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.lightBorder,
    );
  }

  Widget _buildKpiSlot({
    required Widget leading,
    required String value,
    required String label,
    required bool isDark,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        leading,
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Elevated, slightly lighter header strip inside each CosmicCard.
  Widget _buildCardHeaderStrip({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? actionLabel,
    IconData? actionIcon,
    VoidCallback? onAction,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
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
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 9),
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            ),
          ),
          const Spacer(),
          if (actionLabel != null && onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    if (actionIcon != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        actionIcon,
                        size: 14,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHabitsSectionCard({
    required AsyncValue<List<dynamic>> habitsAsync,
    required Color primary,
    required bool isDark,
  }) {
    return CosmicCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCardHeaderStrip(
            icon: Icons.local_fire_department_rounded,
            iconColor: AppColors.warning,
            title: "Today's Habits",
            actionLabel: 'All',
            actionIcon: Icons.arrow_forward_rounded,
            onAction: () => ref.read(navigationTabIndexProvider.notifier).state = 3,
            isDark: isDark,
          ),
          habitsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error loading habits: $e'),
            ),
            data: (habits) {
              if (habits.isEmpty) {
                return InkWell(
                  onTap: () => ref.read(navigationTabIndexProvider.notifier).state = 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No habits scheduled for today. Tap to view Habits.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                  ),
                );
              }

              final visibleHabits = habits.take(4).toList();
              return Column(
                children: visibleHabits.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final hw = entry.value;
                  final isDone = hw.isCompletedToday as bool;
                  final h = hw.habit;
                  final habitColor = Color(h.color as int);

                  return Column(
                    children: [
                      if (idx > 0)
                        Divider(
                          height: 1,
                          indent: 58,
                          color: isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.lightBorder,
                        ),
                      InkWell(
                        onTap: () async {
                          final repo = ref.read(habitRepositoryProvider);
                          await repo.toggleHabitCompletion(h.id);
                          ref.invalidate(habitsListProvider);
                          ref.invalidate(todayHabitMetricsProvider);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: habitColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.bolt_rounded,
                                  size: 18,
                                  color: habitColor,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      h.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        decoration: isDone ? TextDecoration.lineThrough : null,
                                        color: isDone
                                            ? (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)
                                            : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hw.streakDays > 0
                                          ? 'Daily • 🔥 ${hw.streakDays}d streak'
                                          : 'Daily',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: hw.streakDays > 0
                                            ? AppColors.warning
                                            : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDone ? primary : Colors.transparent,
                                  border: Border.all(
                                    color: isDone
                                        ? primary
                                        : (isDark ? Colors.white.withValues(alpha: 0.28) : AppColors.lightBorder),
                                    width: 2,
                                  ),
                                ),
                                child: isDone
                                    ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTopPrioritySectionCard({
    required AsyncValue<List<TaskItem>> prioritiesAsync,
    required Color primary,
    required bool isDark,
  }) {
    return CosmicCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCardHeaderStrip(
            icon: Icons.star_rounded,
            iconColor: primary,
            title: 'Top Priority',
            actionLabel: 'Due Today',
            actionIcon: Icons.calendar_today_rounded,
            onAction: () => ref.read(navigationTabIndexProvider.notifier).state = 1,
            isDark: isDark,
          ),
          prioritiesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (priorities) {
              if (priorities.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'All priorities for today completed. Great momentum! ✨',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                );
              }
              return Column(
                children: priorities.take(3).toList().asMap().entries.map((entry) {
                  final idx = entry.key;
                  final task = entry.value;
                  return Column(
                    children: [
                      if (idx > 0)
                        Divider(
                          height: 1,
                          indent: 16,
                          color: isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.lightBorder,
                        ),
                      _buildInnerPriorityRow(task, primary, isDark),
                    ],
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInnerPriorityRow(TaskItem task, Color primary, bool isDark) {
    final isDone = task.isCompleted;
    return InkWell(
      onTap: () => TaskViewSheet.show(context, task),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3.5,
              color: primary,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _toggleTaskComplete(task),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone ? AppColors.success : Colors.transparent,
                          border: Border.all(
                            color: isDone
                                ? AppColors.success
                                : (isDark ? Colors.white.withValues(alpha: 0.28) : AppColors.lightBorder),
                            width: 2,
                          ),
                        ),
                        child: isDone ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                task.priority.displayName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                              if (task.scheduledTime != null && task.scheduledTime!.isNotEmpty)
                                Text(
                                  '  •  Today, ${TimeUtils.formatTo12Hour(task.scheduledTime)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.warning,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      onPressed: () {
                        ref.read(focusTimerProvider.notifier).linkTask(task.id, task.title);
                        ref.read(focusTimerProvider.notifier).setPreset(task.estimateMinutes, 'focus');
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Focus timer primed for "${task.title}"'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: primary.withValues(alpha: 0.2),
                        foregroundColor: primary,
                        minimumSize: const Size(36, 36),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingTasksSectionCard({
    required AsyncValue<List<TaskItem>> remainingTasksAsync,
    required List<TaskItem> topPriorities,
    required Color primary,
    required bool isDark,
  }) {
    final topIds = topPriorities.take(3).map((t) => t.id).toSet();

    return CosmicCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCardHeaderStrip(
            icon: Icons.calendar_today_rounded,
            iconColor: primary,
            title: 'Upcoming Schedule',
            actionLabel: 'See all',
            actionIcon: Icons.arrow_forward_rounded,
            onAction: () => ref.read(navigationTabIndexProvider.notifier).state = 1,
            isDark: isDark,
          ),
          remainingTasksAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error: $e'),
            ),
            data: (tasks) {
              final otherTasks = tasks.where((t) => !topIds.contains(t.id)).toList();
              final displayList = otherTasks.isNotEmpty ? otherTasks : tasks;

              if (displayList.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'All tasks for today are completed!',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  children: displayList.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final task = entry.value;
                    final isFirst = idx == 0;
                    final isLast = idx == displayList.length - 1;
                    final dotColor = isFirst ? primary : AppColors.secondary;
                    final timeText = (task.scheduledTime != null && task.scheduledTime!.isNotEmpty)
                        ? TimeUtils.formatTo12Hour(task.scheduledTime)
                        : 'Anytime';

                    return Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                      child: InkWell(
                        onTap: () => TaskViewSheet.show(context, task),
                        borderRadius: BorderRadius.circular(10),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dotColor,
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 72,
                              child: Text(
                                timeText,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _toggleTaskComplete(task),
                              child: Icon(
                                task.isCompleted
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 20,
                                color: task.isCompleted ? AppColors.success : primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLearningProgressSectionCard({
    required Roadmap primaryRoadmap,
    Topic? primaryTopic,
    Roadmap? secondaryRoadmap,
    required Color primary,
    required bool isDark,
  }) {
    return CosmicCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCardHeaderStrip(
            icon: Icons.school_rounded,
            iconColor: primary,
            title: 'Learning Progress',
            actionLabel: 'All',
            actionIcon: Icons.arrow_forward_rounded,
            onAction: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RoadmapsScreen()),
              );
            },
            isDark: isDark,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
            child: Column(
              children: [
                _buildRoadmapRow(
                  roadmap: primaryRoadmap,
                  topic: primaryTopic,
                  primary: primary,
                  isDark: isDark,
                ),
                if (secondaryRoadmap != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Divider(
                      height: 1,
                      color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                    ),
                  ),
                  _buildRoadmapRow(
                    roadmap: secondaryRoadmap,
                    topic: null,
                    primary: AppColors.secondary,
                    isDark: isDark,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoadmapRow({
    required Roadmap roadmap,
    required Topic? topic,
    required Color primary,
    required bool isDark,
  }) {
    final pct = (roadmap.progressPercentage * 100).round();
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoadmapDetailScreen(initialRoadmap: roadmap),
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          CosmicProgressRing(
            progress: roadmap.progressPercentage,
            size: 62,
            strokeWidth: 7,
            gradientColors: [AppColors.cosmicIndigoGlow, primary],
            center: Text(
              '$pct%',
              style: TextStyle(
                fontSize: 14,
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
                  roadmap.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  topic != null
                      ? 'Next: ${topic.title} (${topic.completedLessonsCount}/${topic.lessons.length})'
                      : roadmap.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: roadmap.progressPercentage,
                    minHeight: 5,
                    backgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : AppColors.lightBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightCardElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayRoutineSectionCard(
    List<dynamic> blocks,
    Color primary,
    bool isDark,
  ) {
    final activeIdx = blocks.indexWhere((b) => b.isNow() as bool);
    final startIdx = activeIdx >= 0 ? activeIdx : 0;
    final visible = blocks.skip(startIdx).take(3).toList();

    return CosmicCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCardHeaderStrip(
            icon: Icons.schedule_rounded,
            iconColor: AppColors.warning,
            title: "Today's Routine",
            actionLabel: '24h View',
            actionIcon: Icons.arrow_forward_rounded,
            onAction: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RoutineScreen()),
            ),
            isDark: isDark,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            child: Column(
              children: visible.asMap().entries.map((entry) {
                final idx = entry.key;
                final b = entry.value;
                final isNow = b.isNow() as bool;
                final isLast = idx == visible.length - 1;
                return Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isNow ? AppColors.success : b.color as Color,
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 72,
                        child: Text(
                          TimeUtils.formatTo12Hour(b.startTime as String),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b.title as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                      if (isNow)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'NOW',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
