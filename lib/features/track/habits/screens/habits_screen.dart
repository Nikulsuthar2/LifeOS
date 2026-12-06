import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/cosmic_widgets.dart';
import '../../../../core/widgets/empty_state.dart';
import '../providers/habit_provider.dart';
import '../widgets/habit_card.dart';
import '../widgets/habit_week_calendar_bar.dart';
import 'habit_detail_screen.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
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

    final timeOfDayFilters = [
      {'id': 'all', 'label': 'All'},
      {'id': 'morning', 'label': 'Morning'},
      {'id': 'afternoon', 'label': 'Afternoon'},
      {'id': 'evening', 'label': 'Evening'},
      {'id': 'night', 'label': 'Night'},
    ];

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        titleSpacing: AppSpacing.lg,
        elevation: 0,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.bolt_rounded, size: 17, color: primary),
            ),
            const SizedBox(width: 10),
            const Text(
              'Habits',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              viewMode == HabitViewMode.expanded
                  ? Icons.view_agenda_rounded
                  : Icons.format_list_bulleted_rounded,
              size: 22,
            ),
            tooltip: viewMode == HabitViewMode.expanded
                ? 'Switch to Compact View'
                : 'Switch to Detailed View',
            onPressed: () {
              ref.read(habitViewModeProvider.notifier).toggle();
            },
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 22),
            tooltip: 'Create Habit',
            onPressed: () {
              HabitDetailScreen.open(context, isNew: true);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Fixed Top Summary Card (Above WeekBar, always shows All completed/total)
          if (totalToday > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, AppSpacing.lg, 10),
              child: CosmicBannerCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    CosmicProgressRing(
                      progress: pctToday,
                      size: 50,
                      strokeWidth: 5.5,
                      gradientColors: const [AppColors.warning, Color(0xFFFB7185)],
                      center: const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.warning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$completedToday / $totalToday Today',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Best active streak: $topStreak day${topStreak == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${(pctToday * 100).round()}%',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 2. Styled Week Calendar Bar inside CosmicCard
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
            child: CosmicCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              borderRadius: 18,
              child: const HabitWeekCalendarBar(),
            ),
          ),

          // 3. Non-Chip Segmented Tab Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
            child: CosmicSegmentedTabs<Map<String, String>>(
              isScrollable: true,
              items: timeOfDayFilters,
              selected: timeOfDayFilters.firstWhere(
                (f) => f['id'] == selectedFilter,
                orElse: () => timeOfDayFilters.first,
              ),
              labelBuilder: (f) => f['label']!,
              onSelected: (f) {
                ref.read(selectedHabitTimeOfDayFilterProvider.notifier).setFilter(f['id']!);
              },
            ),
          ),

          // 4. Habits List
          Expanded(
            child: habitsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (habits) {
                if (habits.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: EmptyState(
                      icon: Icons.local_fire_department_rounded,
                      title: selectedFilter == 'all'
                          ? 'No habits tracked yet'
                          : 'No $selectedFilter habits',
                      message: 'Build daily rituals that stick and track consistency.',
                      buttonText: 'Create Habit',
                      onButtonPressed: () {
                        HabitDetailScreen.open(context, isNew: true);
                      },
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 104),
                  itemCount: habits.length,
                  itemBuilder: (context, index) {
                    return HabitCard(habitWithStatus: habits[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
