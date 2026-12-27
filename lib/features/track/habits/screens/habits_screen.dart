import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../settings/screens/settings_screen.dart';
import '../providers/habit_provider.dart';
import '../widgets/habit_card.dart';
import '../widgets/habit_week_calendar_bar.dart';
import 'habit_detail_screen.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final habitsAsync = ref.watch(filteredHabitsListProvider);
    final allHabits = ref.watch(habitsListProvider).value ?? [];
    final selectedFilter = ref.watch(selectedHabitTimeOfDayFilterProvider);
    final viewMode = ref.watch(habitViewModeProvider);
    final metricsAsync = ref.watch(todayHabitMetricsProvider);

    final completedToday = metricsAsync.value?['completed'] ?? 0;
    final totalToday = metricsAsync.value?['total'] ?? 0;
    final pctToday = totalToday > 0 ? (completedToday / totalToday) : 0.0;
    final topStreak = allHabits.fold<int>(
      0,
      (maxVal, h) => h.streakDays > maxVal ? h.streakDays : maxVal,
    );

    const timeOfDayFilters = [
      ('all', 'All'),
      ('morning', 'Morning'),
      ('afternoon', 'Afternoon'),
      ('evening', 'Evening'),
      ('night', 'Night'),
    ];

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
        title: Text('Habits', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            icon: Icon(
              viewMode == HabitViewMode.expanded
                  ? Icons.view_agenda_outlined
                  : Icons.format_list_bulleted_rounded,
              size: 21,
              color: textSecondary,
            ),
            tooltip: viewMode == HabitViewMode.expanded
                ? 'Switch to Compact View'
                : 'Switch to Detailed View',
            onPressed: () => ref.read(habitViewModeProvider.notifier).toggle(),
          ),
          IconButton(
            icon: Icon(Icons.add_rounded, size: 22, color: textPrimary),
            tooltip: 'Create Habit',
            onPressed: () => HabitDetailScreen.open(context, isNew: true),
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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Compact Summary Card
          if (totalToday > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.md,
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
              ),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: pctToday,
                            strokeWidth: 4,
                            backgroundColor: border,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.warning),
                          ),
                          Text(
                            '${(pctToday * 100).round()}%',
                            style: AppTypography.tabular(
                              AppTypography.caption(color: textPrimary)
                                  .copyWith(fontSize: 10.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$completedToday of $totalToday completed today',
                            style: AppTypography.body(color: textPrimary)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Best active streak: $topStreak day${topStreak == 1 ? '' : 's'}',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.local_fire_department_rounded, color: AppColors.warning, size: 20),
                  ],
                ),
              ),
            ),

          // 2. Week Calendar Bar (clean, aligned with screen)
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: HabitWeekCalendarBar(),
          ),

          // 3. Time-of-Day Filter Pills
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              0,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: AppFilterChipRow(
              children: timeOfDayFilters
                  .map(
                    (f) => AppFilterChip(
                      label: f.$2,
                      selected: selectedFilter == f.$1,
                      onTap: () => ref
                          .read(selectedHabitTimeOfDayFilterProvider.notifier)
                          .setFilter(f.$1),
                    ),
                  )
                  .toList(),
            ),
          ),

          // 4. Habits List
          Expanded(
            child: habitsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (habits) {
                if (habits.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: AppCard(
                        child: AppEmptyState(
                          icon: Icons.local_fire_department_outlined,
                          message: selectedFilter == 'all'
                              ? 'No habits tracked yet. Build daily rituals that stick.'
                              : 'No $selectedFilter habits scheduled.',
                          actionLabel: 'Create Habit',
                          onAction: () => HabitDetailScreen.open(context, isNew: true),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    0,
                    AppSpacing.screenHorizontal,
                    104,
                  ),
                  itemCount: habits.length,
                  itemBuilder: (context, index) => HabitCard(habitWithStatus: habits[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
