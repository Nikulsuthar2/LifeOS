import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/routine.dart';
import '../../tasks/providers/task_provider.dart';
import '../repositories/routine_repository.dart';

class SelectedRoutineWeekdayNotifier extends Notifier<int> {
  @override
  int build() => DateTime.now().weekday; // 0 = All, 1..7 = Mon..Sun

  @override
  set state(int val) => super.state = val;
}

final selectedRoutineWeekdayProvider =
    NotifierProvider<SelectedRoutineWeekdayNotifier, int>(
  SelectedRoutineWeekdayNotifier.new,
);

final routineBlocksProvider = FutureProvider<List<RoutineBlock>>((ref) async {
  final repo = ref.watch(routineRepositoryProvider);
  return await repo.getRoutineBlocks();
});

final filteredRoutineBlocksProvider = Provider<AsyncValue<List<RoutineBlock>>>((ref) {
  final blocksAsync = ref.watch(routineBlocksProvider);
  final weekday = ref.watch(selectedRoutineWeekdayProvider);
  return blocksAsync.whenData((blocks) {
    if (weekday == 0) return blocks;
    return blocks.where((b) => b.appliesToWeekday(weekday)).toList();
  });
});

final todayRoutineBlocksProvider = Provider<AsyncValue<List<RoutineBlock>>>((ref) {
  final blocksAsync = ref.watch(routineBlocksProvider);
  final selectedDate = ref.watch(selectedTaskDateProvider);
  final weekday = selectedDate.weekday;
  return blocksAsync.whenData(
    (blocks) => blocks.where((b) => b.isActive && b.appliesToWeekday(weekday)).toList(),
  );
});

final currentActiveBlockProvider = Provider<RoutineBlock?>((ref) {
  final blocksAsync = ref.watch(todayRoutineBlocksProvider);
  return blocksAsync.when(
    data: (blocks) {
      try {
        return blocks.firstWhere((b) => b.isNow());
      } catch (_) {
        return null;
      }
    },
    loading: () => null,
    error: (_, _) => null,
  );
});
