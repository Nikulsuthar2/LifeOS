import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/design_system.dart';
import '../providers/focus_provider.dart';
import '../widgets/pomodoro_timer.dart';

class FocusView extends ConsumerWidget {
  const FocusView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final todayMinutesAsync = ref.watch(todayFocusMinutesProvider);
    final weeklyTrendAsync = ref.watch(weeklyFocusTrendProvider);
    final recentSessionsAsync = ref.watch(recentSessionsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Pomodoro Timer
          const PomodoroTimerWidget(),
          const SizedBox(height: AppSpacing.lg),

          // 2. Weekly Trend Bar Chart
          weeklyTrendAsync.when(
            data: (trend) {
              final maxMinutes = trend.fold<int>(60, (prev, m) => m.minutes > prev ? m.minutes : prev);

              return AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Weekly Focus Trend',
                            style: AppTypography.title(color: textPrimary).copyWith(fontSize: 15),
                          ),
                          todayMinutesAsync.when(
                            data: (mins) => Text(
                              '$mins mins today',
                              style: AppTypography.tabular(
                                AppTypography.caption(color: primary)
                                    .copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: border),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                      child: SizedBox(
                        height: 130,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: (maxMinutes + 30).toDouble(),
                            barTouchData: BarTouchData(enabled: false),
                            titlesData: FlTitlesData(
                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (val, meta) {
                                    final index = val.toInt();
                                    if (index >= 0 && index < trend.length) {
                                      return Text(
                                        trend[index].dayName,
                                        style: AppTypography.caption(color: textMuted)
                                            .copyWith(fontSize: 10),
                                      );
                                    }
                                    return const Text('');
                                  },
                                ),
                              ),
                            ),
                            gridData: const FlGridData(show: false),
                            borderData: FlBorderData(show: false),
                            barGroups: List.generate(trend.length, (i) {
                              final m = trend[i];
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: m.minutes.toDouble(),
                                    color: m.minutes > 0 ? primary : border,
                                    width: 14,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),

          // 3. Recent Sessions with Delete option
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Text(
                    'Recent Sessions',
                    style: AppTypography.title(color: textPrimary).copyWith(fontSize: 15),
                  ),
                ),
                Divider(height: 1, thickness: 1, color: border),
                recentSessionsAsync.when(
                  data: (sessions) {
                    if (sessions.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'No recorded sessions yet. Start the timer to log focus time.',
                          style: AppTypography.caption(color: textSecondary),
                        ),
                      );
                    }

                    return Column(
                      children: sessions.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final s = entry.value;
                        final durationText = s.durationSeconds < 60
                            ? '${s.durationSeconds}s'
                            : '${s.durationMinutes} min';
                        return Column(
                          children: [
                            if (idx > 0)
                              Divider(
                                height: 1,
                                indent: 16,
                                color: isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.lightBorder,
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.title,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormat('MMM d, h:mm a').format(s.startedAt),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      durationText,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.softDanger),
                                    visualDensity: VisualDensity.compact,
                                    tooltip: 'Delete session',
                                    onPressed: () async {
                                      await ref.read(focusRepositoryProvider).deleteFocusSession(s.id);
                                      ref.invalidate(recentSessionsProvider);
                                      ref.invalidate(todayFocusMinutesProvider);
                                      ref.invalidate(weeklyFocusTrendProvider);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Error: $err'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
