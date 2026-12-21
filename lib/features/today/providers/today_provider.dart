import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../routine/providers/routine_provider.dart';
import '../../tasks/providers/task_provider.dart';
import '../../track/habits/providers/habit_provider.dart';
import '../models/today_timeline.dart';

/// Optional clock override for deterministic golden and widget tests.
final todayNowProvider = Provider<DateTime>((ref) => DateTime.now());

class TodayEisenhowerFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null; // null = All, 'q1', 'q2', 'q3', 'q4'

  void setFilter(String? quadrant) => state = quadrant;
}

final todayEisenhowerFilterProvider =
    NotifierProvider<TodayEisenhowerFilterNotifier, String?>(
  TodayEisenhowerFilterNotifier.new,
);

/// Combines today's routine blocks, tasks, and habits into one chronological timeline.
final todayTimelineProvider = Provider<AsyncValue<TodayTimelineResult>>((ref) {
  final tasksAsync = ref.watch(tasksListProvider);
  final habitsAsync = ref.watch(habitsListProvider);
  final routineAsync = ref.watch(todayRoutineBlocksProvider);
  final eisenhowerFilter = ref.watch(todayEisenhowerFilterProvider);

  if (tasksAsync.isLoading && !tasksAsync.hasValue) {
    return const AsyncValue.loading();
  }
  if (tasksAsync.hasError) {
    return AsyncValue.error(tasksAsync.error!, tasksAsync.stackTrace!);
  }

  return AsyncValue.data(
    buildTodayTimeline(
      routineBlocks: routineAsync.value ?? const [],
      tasks: tasksAsync.value ?? const [],
      habits: habitsAsync.value ?? const [],
      eisenhowerFilter: eisenhowerFilter,
    ),
  );
});
