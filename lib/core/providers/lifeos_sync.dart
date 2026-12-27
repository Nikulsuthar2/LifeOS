import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/app_database.dart';
import '../../features/gamification/providers/gamification_provider.dart';
import '../../features/goals/providers/goal_provider.dart';
import '../../features/health/providers/health_provider.dart';
import '../../features/learning/providers/roadmap_provider.dart';
import '../../features/tasks/providers/task_provider.dart';
import '../../features/track/habits/providers/habit_provider.dart';

/// Central provider synchronization helper ensuring every screen
/// (Today, Plan, Hub, Health, and Daily Life Score) reflects mutations immediately.
class LifeOsSync {
  const LifeOsSync._();

  static void invalidateTasks(WidgetRef ref) {
    ref.invalidate(tasksListProvider);
    ref.invalidate(calendarTasksProvider);
    ref.invalidate(weekTaskDatesProvider);
    ref.invalidate(topPrioritiesProvider);
    ref.invalidate(todayTaskMetricsProvider);
    ref.invalidate(todayRemainingTasksProvider);
    ref.invalidate(selectedDateTaskMetricsProvider);
    ref.invalidate(allPendingTasksProvider);
    ref.invalidate(goalsListProvider);
    ref.invalidate(projectsListProvider);
    ref.invalidate(roadmapsListProvider);
    ref.invalidate(activeRoadmapSpotlightProvider);
    ref.invalidate(dailyLifeScoreProvider);
    ref.invalidate(activityHeatmapProvider);
    ref.invalidate(gamificationProfileProvider);
    ref.invalidate(gamificationXpLogsProvider);
  }

  static void invalidateHabits(WidgetRef ref) {
    ref.invalidate(habitsListProvider);
    ref.invalidate(todayHabitMetricsProvider);
    ref.invalidate(dailyLifeScoreProvider);
    ref.invalidate(activityHeatmapProvider);
    ref.invalidate(gamificationProfileProvider);
    ref.invalidate(gamificationXpLogsProvider);
  }

  static void invalidateHealth(WidgetRef ref) {
    ref.invalidate(latestVitalsProvider);
    ref.invalidate(todayWaterLogProvider);
    ref.invalidate(sleepLogsProvider);
    ref.invalidate(healthProductsProvider);
    ref.invalidate(takenProductIdsProvider);
    ref.invalidate(workoutsListProvider);
    ref.invalidate(mealsForDateProvider);
    ref.invalidate(dailyLifeScoreProvider);
  }

  static void invalidatePlan(WidgetRef ref) {
    ref.invalidate(goalsListProvider);
    ref.invalidate(projectsListProvider);
    ref.invalidate(roadmapsListProvider);
    ref.invalidate(activeRoadmapSpotlightProvider);
  }

  static void invalidateAll(WidgetRef ref) {
    invalidateTasks(ref);
    invalidateHabits(ref);
    invalidateHealth(ref);
  }
}

class TodayUnifiedProgress {
  final int completed;
  final int total;
  final int tasksCompleted;
  final int tasksTotal;
  final int habitsCompleted;
  final int habitsTotal;

  const TodayUnifiedProgress({
    required this.completed,
    required this.total,
    this.tasksCompleted = 0,
    this.tasksTotal = 0,
    this.habitsCompleted = 0,
    this.habitsTotal = 0,
  });

  double get ratio => total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
}

/// Single source of truth for Today's unified progress stats (Tasks + Habits).
final todayUnifiedProgressProvider = Provider<TodayUnifiedProgress>((ref) {
  final taskMetrics = ref.watch(todayTaskMetricsProvider).value ?? const {'completed': 0, 'total': 0};
  final habitMetrics = ref.watch(todayHabitMetricsProvider).value ?? const {'completed': 0, 'total': 0};

  final tDone = taskMetrics['completed'] ?? 0;
  final tTotal = taskMetrics['total'] ?? 0;
  final hDone = habitMetrics['completed'] ?? 0;
  final hTotal = habitMetrics['total'] ?? 0;

  return TodayUnifiedProgress(
    completed: tDone + hDone,
    total: tTotal + hTotal,
    tasksCompleted: tDone,
    tasksTotal: tTotal,
    habitsCompleted: hDone,
    habitsTotal: hTotal,
  );
});

/// Live task completion counts for a specific Goal, reactive to task mutations.
final goalTaskStatsProvider = FutureProvider.family<Map<String, int>, String>((ref, goalId) async {
  ref.watch(tasksListProvider);
  ref.watch(todayTaskMetricsProvider);
  final db = await AppDatabase.instance.database;
  final rows = await db.query(
    'tasks',
    columns: ['status'],
    where: 'goal_id = ?',
    whereArgs: [goalId],
  );
  final completed = rows.where((r) => r['status'] == 'completed').length;
  return {'completed': completed, 'total': rows.length};
});
