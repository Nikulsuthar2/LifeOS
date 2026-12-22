import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/habit.dart';
import '../../../core/models/task.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/widgets/design_system.dart';
import '../../../shared/widgets/app_modules_drawer.dart';
import '../../../shared/widgets/main_tab_app_bar.dart';
import '../../../shared/widgets/unified_capture_sheet.dart';
import '../../health/providers/health_provider.dart';
import '../../health/repositories/health_repository.dart';
import '../../health/screens/health_screen.dart';
import '../../routine/providers/routine_provider.dart';
import '../../routine/screens/routine_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../../tasks/widgets/task_view_sheet.dart';
import '../../tasks/widgets/week_calendar_bar.dart';
import '../../track/focus/screens/focus_screen.dart';
import '../../track/habits/providers/habit_provider.dart';
import '../../track/habits/screens/habit_detail_screen.dart';
import '../../track/habits/screens/habits_screen.dart';
import '../models/today_timeline.dart';
import '../providers/today_provider.dart';

/// shadcn / iOS-style Today screen:
/// - Fully theme-aware (Light & Dark + custom accent color)
/// - Single prominent Now / Next spotlight card
/// - Inset-grouped AppCards for Timeline (grouped by Night/Morning/Afternoon/Evening), Anytime, and Habits
/// - Habits include direct drill-down to HabitsScreen ("Analyze") and HabitDetailScreen
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final Map<String, bool> _periodExpandedOverrides = {};
  Timer? _clockTimer;
  int _lastMinute = DateTime.now().minute;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      final currentMinute = DateTime.now().minute;
      if (currentMinute != _lastMinute && mounted) {
        _lastMinute = currentMinute;
        ref.invalidate(todayNowProvider);
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _dayPeriodLabel(int minutes) {
    final hour = minutes ~/ 60;
    if (hour < 5) return 'Night';
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  AppCategory _taskCategory(TaskItem task) {
    if (task.roadmapTopicId != null) return AppCategory.learning;
    if (task.goalId != null || task.projectId != null) return AppCategory.work;
    return AppCategory.personal;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final selectedDate = ref.watch(selectedTaskDateProvider);
    final isCalendarExpanded = ref.watch(weekCalendarExpandedProvider);
    final dateStr = DateFormat('EEE, MMM d').format(selectedDate);

    final progress = ref.watch(todayUnifiedProgressProvider);
    final timelineAsync = ref.watch(todayTimelineProvider);
    final activeBlock = ref.watch(currentActiveBlockProvider);
    final eisenhowerFilter = ref.watch(todayEisenhowerFilterProvider);
    final waterAsync = ref.watch(todayWaterLogProvider);
    final sleepAsync = ref.watch(sleepLogsProvider);

    const eisenhowerOptions = <(String?, String)>[
      (null, 'All'),
      ('q1', 'Q1 Do'),
      ('q2', 'Q2 Plan'),
      ('q3', 'Q3 Delegate'),
      ('q4', 'Q4 Drop'),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: bg,
        drawer: const AppModulesDrawer(),
        appBar: MainTabAppBar(
          title: dateStr,
          settingsButtonKey: const Key('today_settings_button'),
          titleWidget: InkWell(
            key: const Key('today_calendar_toggle'),
            onTap: () => ref.read(weekCalendarExpandedProvider.notifier).toggle(),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today_outlined, size: 16, color: textSecondary),
                  const SizedBox(width: 8),
                  Text(dateStr, style: AppTypography.title(color: textPrimary)),
                  const SizedBox(width: 4),
                  Icon(
                    isCalendarExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      body: RefreshIndicator(
          color: primary,
          onRefresh: () async => LifeOsSync.invalidateAll(ref),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // 1. Greeting + Compact Progress + Single Now/Next Spotlight + Filter Strip
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(_greeting(), style: AppTypography.display(color: textPrimary)),
                          ),
                          _TodayProgressPills(
                            key: const Key('today_progress_ring'),
                            tasksCompleted: progress.tasksCompleted,
                            tasksTotal: progress.tasksTotal,
                            habitsCompleted: progress.habitsCompleted,
                            habitsTotal: progress.habitsTotal,
                          ),
                        ],
                      ),

                      if (isCalendarExpanded) ...[
                        const SizedBox(height: AppSpacing.md),
                        const WeekCalendarBar(padding: EdgeInsets.zero),
                      ],
                      const SizedBox(height: AppSpacing.lg),

                      // 2. Single Prominent Now / Next Spotlight Card
                      _SpotlightNowCard(
                        activeBlockTitle: activeBlock?.title,
                        activeBlockRange: activeBlock != null
                            ? '${TimeUtils.formatTo12Hour(activeBlock.startTime)} – ${TimeUtils.formatTo12Hour(activeBlock.endTime)}'
                            : null,
                        nextUpLabel: timelineAsync.value?.nextUpLabel,
                        waterDrank: waterAsync.value?.glassesDrank ?? 0,
                        waterTarget: waterAsync.value?.targetGlasses ?? 8,
                        lastSleepMinutes: sleepAsync.value?.isNotEmpty == true
                            ? sleepAsync.value!.first.durationMinutes
                            : null,
                        onAddWater: () async {
                          HapticFeedback.lightImpact();
                          final current = waterAsync.value;
                          final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
                          await ref.read(healthRepositoryProvider).updateWaterGlasses(
                                todayKey,
                                (current?.glassesDrank ?? 0) + 1,
                              );
                          LifeOsSync.invalidateHealth(ref);
                        },
                        onSleepTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const HealthScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // 3. Priority Filter Row
                      AppFilterChipRow(
                        children: eisenhowerOptions
                            .map(
                              (opt) => AppFilterChip(
                                key: Key('eisenhower_chip_${opt.$1 ?? 'all'}'),
                                label: opt.$2,
                                selected: eisenhowerFilter == opt.$1,
                                onTap: () => ref.read(todayEisenhowerFilterProvider.notifier).setFilter(opt.$1),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),

              // 4. shadcn / iOS Inset-Grouped Sections
              ...timelineAsync.when(
                data: (timeline) {
                  final hasAny = timeline.timedEntries.isNotEmpty ||
                      timeline.anytimeTasks.isNotEmpty ||
                      timeline.habits.isNotEmpty;

                  if (!hasAny) {
                    return [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
                          child: AppCard(
                            child: AppEmptyState(
                              icon: Icons.check_circle_outline_rounded,
                              message: 'Nothing planned for today yet.',
                              actionLabel: 'Capture task',
                              onAction: () => UnifiedCaptureSheet.show(context),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 110)),
                    ];
                  }

                  final slivers = <Widget>[];
                  final now = ref.watch(todayNowProvider);
                  final nowMinutes = now.hour * 60 + now.minute;

                  // Timeline Section: group by Night/Morning/Afternoon/Evening;
                  // auto-expand only the current period (or first active period), others expand on tap.
                  if (timeline.timedEntries.isNotEmpty) {
                    slivers.add(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.sm,
                            AppSpacing.screenHorizontal,
                            AppSpacing.cardGap,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _buildGroupedTimelineCards(
                              context,
                              timeline.timedEntries,
                              nowMinutes,
                              isDark: isDark,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  // Anytime Section (grouped AppCard)
                  if (timeline.anytimeTasks.isNotEmpty) {
                    slivers.add(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.sm,
                            AppSpacing.screenHorizontal,
                            AppSpacing.cardGap,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SectionHeader(title: 'Anytime'),
                              AppCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Column(
                                  children: _withHairlineDividers(
                                    timeline.anytimeTasks
                                        .map((t) => _buildTaskRow(context, t, timeLabel: 'Anytime'))
                                        .toList(),
                                    isDark: isDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  // Habits Section (grouped AppCard with Analyze drill-down & per-habit detail)
                  if (timeline.habits.isNotEmpty) {
                    slivers.add(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenHorizontal,
                            AppSpacing.sm,
                            AppSpacing.screenHorizontal,
                            110,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SectionHeader(
                                title: 'Habits',
                                actionLabel: 'Analyze',
                                onActionTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const HabitsScreen()),
                                ),
                              ),
                              AppCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Column(
                                  children: _withHairlineDividers(
                                    timeline.habits.map((item) {
                                      final h = item.habit;
                                      final timeStr = h.timeOfDay == 'all'
                                          ? (item.streakDays > 0 ? '${item.streakDays}d' : 'Daily')
                                          : '${h.timeOfDay[0].toUpperCase()}${h.timeOfDay.substring(1)}';
                                      return TimeBlockRow(
                                        timeLabel: timeStr,
                                        title: h.title,
                                        category: AppCategory.fromString(h.category),
                                        isCompleted: item.isCompletedToday,
                                        onTap: () => HabitDetailScreen.open(context, habit: h),
                                        trailing: _ThreeStateHabitCheckbox(
                                          key: Key('habit_toggle_${h.id}'),
                                          status: item.todayStatus,
                                          onTap: () async {
                                            HapticFeedback.lightImpact();
                                            final dateKey = DateFormat('yyyy-MM-dd').format(selectedDate);
                                            await ref
                                                .read(habitRepositoryProvider)
                                                .cycleHabitDayStatus(h.id, dateKey);
                                            LifeOsSync.invalidateHabits(ref);
                                          },
                                        ),
                                      );
                                    }).toList(),
                                    isDark: isDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  } else {
                    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 110)));
                  }

                  return slivers;
                },
                loading: () => const [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xxl),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                ],
                error: (e, _) => [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
                      child: AppCard(
                        child: AppEmptyState(
                          icon: Icons.error_outline_rounded,
                          message: 'Could not load today\'s timeline.',
                          actionLabel: 'Retry',
                          onAction: () => LifeOsSync.invalidateAll(ref),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGroupedTimelineCards(
    BuildContext context,
    List<TodayTimelineEntry> entries,
    int nowMinutes, {
    required bool isDark,
  }) {
    if (entries.isEmpty) return const [];

    final primary = Theme.of(context).colorScheme.primary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    // Group entries by Night / Morning / Afternoon / Evening
    final grouped = <String, List<TodayTimelineEntry>>{};
    for (final entry in entries) {
      final period = _dayPeriodLabel(entry.sortMinutes);
      grouped.putIfAbsent(period, () => []).add(entry);
    }

    final currentPeriod = _dayPeriodLabel(nowMinutes);
    final defaultExpandedPeriod = grouped.containsKey(currentPeriod)
        ? currentPeriod
        : grouped.keys.first;

    final widgets = <Widget>[];
    bool isFirstSection = true;

    for (final mapEntry in grouped.entries) {
      final period = mapEntry.key;
      final periodEntries = mapEntry.value;
      final isExpanded = _periodExpandedOverrides[period] ?? (period == defaultExpandedPeriod);

      final itemCount = periodEntries.fold<int>(
        0,
        (sum, e) => sum + switch (e) {
          RoutineBandEntry(:final nestedTasks) => 1 + nestedTasks.length,
          ScheduledTaskEntry() => 1,
        },
      );

      final periodRows = <Widget>[];
      bool insertedNowLine = period != currentPeriod;

      for (final entry in periodEntries) {
        if (!insertedNowLine && entry.sortMinutes > nowMinutes) {
          periodRows.add(_CurrentTimeIndicator(nowMinutes: nowMinutes));
          insertedNowLine = true;
        }

        switch (entry) {
          case RoutineBandEntry(:final block, :final nestedTasks):
            final blockCat = AppCategory.fromString(block.category);
            periodRows.add(
              TimeBlockRow(
                key: Key('routine_band_${block.id}'),
                timeLabel: TimeUtils.formatTo12Hour(block.startTime),
                title: block.title,
                category: blockCat,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RoutineScreen()),
                ),
              ),
            );
            if (nestedTasks.isNotEmpty) {
              final nestedBg = isDark
                  ? AppColors.darkCardElevated.withValues(alpha: 0.55)
                  : AppColors.lightCardElevated.withValues(alpha: 0.75);
              periodRows.add(
                Container(
                  margin: const EdgeInsets.only(left: 12, bottom: AppSpacing.xs),
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: nestedBg,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(AppRadius.sm),
                      bottomRight: Radius.circular(AppRadius.sm),
                    ),
                    border: Border(
                      left: BorderSide(
                        color: blockCat.color.withValues(alpha: 0.55),
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    children: _withHairlineDividers(
                      nestedTasks
                          .map(
                            (task) => _buildTaskRow(
                              context,
                              task,
                              timeLabel: TimeUtils.formatTo12Hour(task.scheduledTime!),
                            ),
                          )
                          .toList(),
                      isDark: isDark,
                    ),
                  ),
                ),
              );
            }
          case ScheduledTaskEntry(:final task):
            periodRows.add(
              _buildTaskRow(
                context,
                task,
                timeLabel: TimeUtils.formatTo12Hour(task.scheduledTime!),
              ),
            );
        }
      }

      if (!insertedNowLine) {
        periodRows.add(_CurrentTimeIndicator(nowMinutes: nowMinutes));
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  key: Key('today_period_toggle_$period'),
                  onTap: () => setState(() => _periodExpandedOverrides[period] = !isExpanded),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        Icon(
                          period == 'Morning'
                              ? Icons.wb_sunny_outlined
                              : (period == 'Afternoon'
                                  ? Icons.light_mode_outlined
                                  : (period == 'Evening'
                                      ? Icons.wb_twilight_rounded
                                      : Icons.nights_stay_outlined)),
                          size: 16,
                          color: textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(period, style: AppTypography.title(color: textPrimary)),
                        const SizedBox(width: AppSpacing.sm),
                        if (!isExpanded)
                          Text(
                            '· $itemCount items',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                          size: 18,
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (isFirstSection)
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RoutineScreen()),
                  ),
                  child: Text('Routine', style: AppTypography.caption(color: primary)),
                ),
            ],
          ),
        ),
      );

      if (isExpanded) {
        widgets.add(
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: _withHairlineDividers(periodRows, isDark: isDark),
            ),
          ),
        );
      }

      widgets.add(const SizedBox(height: AppSpacing.md));
      isFirstSection = false;
    }

    return widgets;
  }

  Widget _buildTaskRow(
    BuildContext context,
    TaskItem task, {
    required String timeLabel,
  }) {
    return TimeBlockRow(
      timeLabel: timeLabel,
      title: task.title,
      category: _taskCategory(task),
      isCompleted: task.isCompleted,
      onTap: () => TaskViewSheet.show(context, task),
      onLongPress: () => FocusScreen.open(context),
      trailing: _CompletionCheckbox(
        key: Key('task_toggle_${task.id}'),
        isCompleted: task.isCompleted,
        onTap: () async {
          HapticFeedback.lightImpact();
          await ref.read(taskRepositoryProvider).toggleTaskCompletion(
                task.id,
                !task.isCompleted,
              );
          LifeOsSync.invalidateTasks(ref);
        },
      ),
    );
  }

  List<Widget> _withHairlineDividers(List<Widget> children, {required bool isDark}) {
    final dividerColor = isDark ? AppColors.darkBorderSubtle : AppColors.lightBorderSubtle;
    final result = <Widget>[];
    for (int i = 0; i < children.length; i++) {
      result.add(children[i]);
      if (i < children.length - 1) {
        result.add(Divider(height: 1, thickness: 1, color: dividerColor));
      }
    }
    return result;
  }
}

class _SpotlightNowCard extends StatelessWidget {
  final String? activeBlockTitle;
  final String? activeBlockRange;
  final String? nextUpLabel;
  final int waterDrank;
  final int waterTarget;
  final int? lastSleepMinutes;
  final VoidCallback onAddWater;
  final VoidCallback onSleepTap;

  const _SpotlightNowCard({
    required this.activeBlockTitle,
    required this.activeBlockRange,
    required this.nextUpLabel,
    required this.waterDrank,
    required this.waterTarget,
    required this.lastSleepMinutes,
    required this.onAddWater,
    required this.onSleepTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final isNow = activeBlockTitle != null;
    final eyebrow = isNow ? 'NOW' : 'NEXT';
    final headline = activeBlockTitle ?? nextUpLabel ?? 'Free Focus Window';
    final sleepText = lastSleepMinutes != null
        ? '${lastSleepMinutes! ~/ 60}h ${lastSleepMinutes! % 60}m sleep'
        : 'Log sleep';

    return AppCard(
      key: const Key('today_now_card'),
      accentEdgeColor: primary,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                eyebrow,
                style: AppTypography.caption(color: primary).copyWith(letterSpacing: 1.0),
              ),
              const Spacer(),
              if (activeBlockRange != null)
                Text(
                  activeBlockRange!,
                  style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(headline, style: AppTypography.title(color: textPrimary)),
          if (isNow && nextUpLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Next: $nextUpLabel', style: AppTypography.caption(color: textSecondary)),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _QuickActionPill(
                key: const Key('today_water_pill'),
                label: 'Water $waterDrank/$waterTarget · +1',
                dotColor: AppCategory.health.color,
                onTap: onAddWater,
              ),
              _QuickActionPill(
                key: const Key('today_sleep_pill'),
                label: sleepText,
                dotColor: AppCategory.sleep.color,
                onTap: onSleepTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final VoidCallback onTap;

  const _QuickActionPill({
    super.key,
    required this.label,
    required this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(color: border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: AppSpacing.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppSpacing.categoryDotSize,
                height: AppSpacing.categoryDotSize,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                label,
                style: AppTypography.tabular(AppTypography.caption(color: textColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayProgressPills extends StatelessWidget {
  final int tasksCompleted;
  final int tasksTotal;
  final int habitsCompleted;
  final int habitsTotal;

  const _TodayProgressPills({
    super.key,
    required this.tasksCompleted,
    required this.tasksTotal,
    required this.habitsCompleted,
    required this.habitsTotal,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline_rounded, size: 14, color: AppCategory.work.color),
          const SizedBox(width: 4),
          Text(
            'Tasks $tasksCompleted/$tasksTotal',
            style: AppTypography.tabular(AppTypography.caption(color: textPrimary)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: Container(width: 1, height: 12, color: border),
          ),
          Icon(Icons.repeat_rounded, size: 14, color: AppCategory.learning.color),
          const SizedBox(width: 4),
          Text(
            'Habits $habitsCompleted/$habitsTotal',
            style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _CurrentTimeIndicator extends StatelessWidget {
  final int nowMinutes;
  const _CurrentTimeIndicator({required this.nowMinutes});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final h = (nowMinutes ~/ 60).toString().padLeft(2, '0');
    final m = (nowMinutes % 60).toString().padLeft(2, '0');
    final label = TimeUtils.formatTo12Hour('$h:$m');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: primary.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Text(
                  'Now · $label',
                  style: AppTypography.tabular(
                    AppTypography.caption(color: primary).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Container(
              height: 1.5,
              color: primary.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreeStateHabitCheckbox extends StatelessWidget {
  final HabitDayStatus status;
  final VoidCallback onTap;

  const _ThreeStateHabitCheckbox({
    super.key,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final checkColor = Theme.of(context).colorScheme.onPrimary;
    final borderColor = isDark ? AppColors.darkTextTertiary : AppColors.lightTextMuted;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final isDone = status == HabitDayStatus.done;
    final isFail = status == HabitDayStatus.fail;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        width: AppSpacing.minTapTarget,
        height: AppSpacing.minTapTarget,
        child: Center(
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppDurations.fast,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isDone
                  ? primary
                  : (isFail ? AppColors.urgent.withValues(alpha: 0.16) : Colors.transparent),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDone ? primary : (isFail ? AppColors.urgent : borderColor),
                width: 1.5,
              ),
            ),
            child: isDone
                ? Icon(Icons.check_rounded, size: 15, color: checkColor)
                : (isFail
                    ? const Icon(Icons.close_rounded, size: 15, color: AppColors.urgent)
                    : null),
          ),
        ),
      ),
    );
  }
}

class _CompletionCheckbox extends StatelessWidget {
  final bool isCompleted;
  final VoidCallback onTap;

  const _CompletionCheckbox({
    super.key,
    required this.isCompleted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final checkColor = Theme.of(context).colorScheme.onPrimary;
    final borderColor = isDark ? AppColors.darkTextTertiary : AppColors.lightTextMuted;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        width: AppSpacing.minTapTarget,
        height: AppSpacing.minTapTarget,
        child: Center(
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : AppDurations.fast,
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isCompleted ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isCompleted ? primary : borderColor,
                width: 1.5,
              ),
            ),
            child: isCompleted ? Icon(Icons.check_rounded, size: 15, color: checkColor) : null,
          ),
        ),
      ),
    );
  }
}
