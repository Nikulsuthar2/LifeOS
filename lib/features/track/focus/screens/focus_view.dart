import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/cosmic_widgets.dart';
import '../providers/focus_provider.dart';
import '../widgets/pomodoro_timer.dart';

class FocusView extends ConsumerWidget {
  const FocusView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final todayMinutesAsync = ref.watch(todayFocusMinutesProvider);
    final weeklyTrendAsync = ref.watch(weeklyFocusTrendProvider);
    final recentSessionsAsync = ref.watch(recentSessionsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Cosmic Pomodoro Timer
          const PomodoroTimerWidget(),
          const SizedBox(height: 16),

          // 2. Weekly Trend Bar Chart inside CosmicCard
          weeklyTrendAsync.when(
            data: (trend) {
              final maxMinutes = trend.fold<int>(60, (prev, m) => m.minutes > prev ? m.minutes : prev);

              return CosmicCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCardElevated : const Color(0xFFF5F5FA),
                        border: Border(
                          bottom: BorderSide(
                            color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Weekly Focus Trend',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                          ),
                          todayMinutesAsync.when(
                            data: (mins) => Text(
                              '$mins mins today',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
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
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                        ),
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
                                    color: m.minutes > 0
                                        ? primary
                                        : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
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
          const SizedBox(height: 16),

          // 3. Recent Sessions with Delete option
          CosmicCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCardElevated : const Color(0xFFF5F5FA),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Recent Sessions',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                recentSessionsAsync.when(
                  data: (sessions) {
                    if (sessions.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'No recorded sessions yet. Start the timer to log focus time.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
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
