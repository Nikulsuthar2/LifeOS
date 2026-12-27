import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/lifeos_sync.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../gamification/providers/gamification_provider.dart';
import '../../gamification/widgets/unified_life_score_heatmap_card.dart';
import '../../health/providers/health_provider.dart';
import '../../plan/providers/plan_provider.dart';
import '../../settings/screens/settings_screen.dart';
import '../../tasks/providers/task_provider.dart';
import '../../track/focus/providers/focus_provider.dart';
import '../../track/habits/providers/habit_provider.dart';
import '../../wheel_of_life/models/wheel_of_life.dart';
import '../../wheel_of_life/providers/wheel_of_life_provider.dart';
import '../../wheel_of_life/screens/wheel_of_life_screen.dart';
import '../../wheel_of_life/widgets/wheel_of_life_chart.dart';

/// Unified Life Analytics page:
/// Combines Daily Life Score, 12-week Consistency Heatmap, 7-day Focus BarChart,
/// Task & Priority metrics, per-Habit consistency, Goals progress, and Health 7-day metrics.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final progress = ref.watch(todayUnifiedProgressProvider);
    final lifeScoreAsync = ref.watch(dailyLifeScoreProvider);
    final focusMinutesAsync = ref.watch(todayFocusMinutesProvider);
    final weeklyFocusAsync = ref.watch(weeklyFocusTrendProvider);
    final taskMetricsAsync = ref.watch(todayTaskMetricsProvider);
    final pendingTasksAsync = ref.watch(allPendingTasksProvider);
    final habitsAsync = ref.watch(habitsListProvider);
    final planAsync = ref.watch(planHierarchyProvider);
    final waterAsync = ref.watch(todayWaterLogProvider);
    final sleepAsync = ref.watch(sleepLogsProvider);
    final workoutsAsync = ref.watch(workoutsListProvider);
    final vitalsAsync = ref.watch(latestVitalsProvider);

    final habits = habitsAsync.value ?? [];
    final habitsDone = habits.where((h) => h.isCompletedToday).length;
    final bestStreak = habits.fold<int>(0, (m, h) => h.streakDays > m ? h.streakDays : m);

    final planNodes = planAsync.value?.goalNodes ?? [];
    final goalsDone = planNodes.fold<int>(0, (s, n) => s + n.completedCount);
    final goalsTotal = planNodes.fold<int>(0, (s, n) => s + n.totalCount);

    final sleepLogs = sleepAsync.value ?? [];
    final avgSleepMin = sleepLogs.isEmpty
        ? 0
        : sleepLogs.take(7).fold<int>(0, (s, e) => s + e.durationMinutes) ~/
            sleepLogs.take(7).length;

    final pendingTasks = pendingTasksAsync.value ?? [];
    final q1Count = pendingTasks.where((t) => t.resolvedQuadrant == 'q1').length;
    final q2Count = pendingTasks.where((t) => t.resolvedQuadrant == 'q2').length;
    final q3Count = pendingTasks.where((t) => t.resolvedQuadrant == 'q3').length;
    final q4Count = pendingTasks.where((t) => t.resolvedQuadrant == 'q4').length;
    final latestWheel = ref.watch(latestWheelSnapshotProvider).value;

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
        title: Text('Life Analytics', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, size: 21, color: textSecondary),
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
          AppSpacing.xxxl,
        ),
        children: [
          // 1. Today Execution & Life Score Hero
          AppCard(
            accentEdgeColor: primary,
            child: Row(
              children: [
                ProgressRing.card(completed: progress.completed, total: progress.total),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Today\'s Execution', style: AppTypography.title(color: textPrimary)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Life Score: ${lifeScoreAsync.value ?? 0} • Focus: ${focusMinutesAsync.value ?? 0} min',
                        style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // 2. Full-Width 12-Week Consistency Heatmap
          const UnifiedLifeScoreHeatmapCard(),
          const SizedBox(height: AppSpacing.lg),

          // 3. 7-Day Focus Trend Chart
          const SectionHeader(title: 'Focus Trend (7 Days)'),
          AppCard(
            child: weeklyFocusAsync.when(
              data: (trend) {
                final maxVal = trend.fold<int>(30, (m, e) {
                  return e.minutes > m ? e.minutes : m;
                });
                final totalWeekMin = trend.fold<int>(0, (s, e) => s + e.minutes);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalWeekMin min total this week',
                      style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      height: 140,
                      child: BarChart(
                        BarChartData(
                          maxY: maxVal.toDouble() * 1.2,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  final idx = val.toInt();
                                  if (idx < 0 || idx >= trend.length) return const SizedBox.shrink();
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      trend[idx].dayName,
                                      style: AppTypography.caption(color: textSecondary),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (int i = 0; i < trend.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: trend[i].minutes.toDouble(),
                                    color: primary,
                                    width: 16,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
              error: (_, _) => const Text('Could not load focus trend.'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 4. Tasks & Priority Breakdown (with Quadrant Donut Chart)
          const SectionHeader(title: 'Tasks & Priorities'),
          AppCard(
            child: Column(
              children: [
                if (pendingTasks.isNotEmpty) ...[
                  SizedBox(
                    height: 132,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 30,
                              sections: [
                                if (q1Count > 0)
                                  PieChartSectionData(
                                    value: q1Count.toDouble(),
                                    color: AppColors.urgent,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                if (q2Count > 0)
                                  PieChartSectionData(
                                    value: q2Count.toDouble(),
                                    color: primary,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                if (q3Count > 0)
                                  PieChartSectionData(
                                    value: q3Count.toDouble(),
                                    color: AppColors.warning,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                if (q4Count > 0)
                                  PieChartSectionData(
                                    value: q4Count.toDouble(),
                                    color: textSecondary,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _LegendRow(label: 'Q1 Do First', count: q1Count, color: AppColors.urgent),
                              const SizedBox(height: 6),
                              _LegendRow(label: 'Q2 Schedule', count: q2Count, color: primary),
                              const SizedBox(height: 6),
                              _LegendRow(label: 'Q3 Delegate', count: q3Count, color: AppColors.warning),
                              const SizedBox(height: 6),
                              _LegendRow(label: 'Q4 Eliminate', count: q4Count, color: textSecondary),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 20, color: border),
                ],
                _MetricRow(
                  label: 'Completed Today',
                  value:
                      '${taskMetricsAsync.value?['completed'] ?? 0} / ${taskMetricsAsync.value?['total'] ?? 0}',
                  color: primary,
                ),
                Divider(height: 20, color: border),
                _MetricRow(
                  label: 'Open Backlog',
                  value: '${pendingTasks.length} pending',
                  color: AppCategory.personal.color,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 5. Sleep Trend (7 Days LineChart)
          if (sleepLogs.isNotEmpty) ...[
            const SectionHeader(title: 'Sleep Trend (Recent Logs)'),
            AppCard(
              child: Builder(
                builder: (context) {
                  final recentSleep = sleepLogs.take(7).toList().reversed.toList();
                  final sleepColor = AppCategory.sleep.color;
                  return SizedBox(
                    height: 140,
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: 12,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: 4,
                          getDrawingHorizontalLine: (_) => FlLine(
                            color: border.withValues(alpha: 0.5),
                            strokeWidth: 0.8,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 4,
                              reservedSize: 28,
                              getTitlesWidget: (val, _) => Text(
                                '${val.toInt()}h',
                                style: AppTypography.tabular(
                                  AppTypography.caption(color: textSecondary).copyWith(fontSize: 10),
                                ),
                              ),
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt();
                                if (idx < 0 || idx >= recentSleep.length) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    recentSleep[idx].dateStr.length >= 10
                                        ? recentSleep[idx].dateStr.substring(5)
                                        : recentSleep[idx].dateStr,
                                    style: AppTypography.caption(color: textSecondary)
                                        .copyWith(fontSize: 10),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (int i = 0; i < recentSleep.length; i++)
                                FlSpot(
                                  i.toDouble(),
                                  (recentSleep[i].durationMinutes / 60.0).clamp(0.0, 12.0),
                                ),
                            ],
                            isCurved: true,
                            color: sleepColor,
                            barWidth: 2.5,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: sleepColor.withValues(alpha: 0.14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // 6. Wheel of Life Balance Summary
          const SectionHeader(title: 'Wheel of Life'),
          AppCard(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WheelOfLifeScreen()),
            ),
            child: Builder(
              builder: (context) {
                final wheel = latestWheel ??
                    WheelSnapshot.initial(
                      dateStr: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                    );
                return Row(
                  children: [
                    WheelOfLifeChart(snapshot: wheel, size: 88, compact: true),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            latestWheel == null
                                ? 'No Check-ins Yet'
                                : 'Balance: ${wheel.averageScore.toStringAsFixed(1)} / 10',
                            style: AppTypography.title(color: textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Work ${wheel.averageForPillar(WheelPillar.work).toStringAsFixed(1)} · '
                            'Health ${wheel.averageForPillar(WheelPillar.health).toStringAsFixed(1)} · '
                            'Rel ${wheel.averageForPillar(WheelPillar.relationship).toStringAsFixed(1)}',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Lowest: ${wheel.lowestArea.label} (${wheel.scoreFor(wheel.lowestArea)}/10)',
                            style: AppTypography.caption(color: wheel.lowestArea.color)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: textSecondary),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 5. Habits Consistency
          if (habits.isNotEmpty) ...[
            const SectionHeader(title: 'Habit Consistency'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MetricRow(
                    label: 'Today',
                    value: '$habitsDone / ${habits.length} • Best streak ${bestStreak}d',
                    color: AppCategory.learning.color,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ...habits.take(5).map(
                    (h) {
                      final doneDays = h.weekCompletedCount;
                      final eligible = h.weekEnabledCount;
                      final ratio = eligible > 0 ? (doneDays / eligible).clamp(0.0, 1.0) : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    h.habit.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption(color: textPrimary),
                                  ),
                                ),
                                Text(
                                  '$doneDays/${eligible > 0 ? eligible : 7}d (${h.streakDays}d streak)',
                                  style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 5,
                                backgroundColor: border,
                                valueColor: AlwaysStoppedAnimation<Color>(AppCategory.learning.color),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // 6. Goals & Health Summary
          const SectionHeader(title: 'Goals & Health'),
          AppCard(
            child: Column(
              children: [
                _MetricRow(
                  label: 'Goals & Milestones',
                  value: '$goalsDone / $goalsTotal items',
                  color: AppCategory.work.color,
                ),
                Divider(height: 20, color: border),
                _MetricRow(
                  label: 'Hydration Today',
                  value: '${waterAsync.value?.glassesDrank ?? 0} / ${waterAsync.value?.targetGlasses ?? 8} glasses',
                  color: AppCategory.health.color,
                ),
                Divider(height: 20, color: border),
                _MetricRow(
                  label: '7-Day Avg Sleep',
                  value: avgSleepMin > 0 ? '${avgSleepMin ~/ 60}h ${avgSleepMin % 60}m' : 'No logs',
                  color: AppCategory.sleep.color,
                ),
                Divider(height: 20, color: border),
                _MetricRow(
                  label: 'Workouts Logged',
                  value: '${(workoutsAsync.value ?? []).length} sessions',
                  color: AppCategory.health.color,
                ),
                Divider(height: 20, color: border),
                _MetricRow(
                  label: 'Latest Weight / BMI',
                  value: vitalsAsync.value?.weightKg != null
                      ? '${vitalsAsync.value!.weightKg} kg • BMI ${vitalsAsync.value!.bmi?.toStringAsFixed(1) ?? '--'}'
                      : 'No vitals',
                  color: AppCategory.meals.color,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _LegendRow({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: AppTypography.caption(color: textSecondary)),
        ),
        Text(
          '$count',
          style: AppTypography.tabular(
            AppTypography.caption(color: textPrimary).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(label, style: AppTypography.body(color: textPrimary))),
        Text(value, style: AppTypography.tabular(AppTypography.caption(color: textSecondary))),
      ],
    );
  }
}
